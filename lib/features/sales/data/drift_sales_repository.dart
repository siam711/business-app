import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../cash/data/cash_tables.dart';
import '../../parties/domain/party.dart';
import '../../products/domain/product.dart';
import '../domain/sale.dart';
import '../domain/sales_repository.dart';

class DriftSalesRepository implements SalesRepository {
  DriftSalesRepository(this._db, this._businessId, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final String _businessId;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<Sale> confirmSale({
    String? partyId,
    required List<SaleLineInput> lines,
    required int paidPaisa,
    String? note,
  }) async {
    if (lines.isEmpty) throw const AppException('কমপক্ষে একটি পণ্য যোগ করুন।');
    for (final l in lines) {
      if (l.qtyMilli <= 0) {
        throw const AppException('পরিমাণ শূন্যের বেশি হতে হবে।');
      }
      if (l.unitPricePaisa < 0) {
        throw const AppException('দাম ঋণাত্মক হতে পারে না।');
      }
    }
    final needed = <String, int>{};
    for (final l in lines) {
      needed[l.productId] = (needed[l.productId] ?? 0) + l.qtyMilli;
    }

    final saleId = _uuid.v4();
    final at = _now();

    return _db.transaction(() async {
      // পণ্য ও স্টক যাচাই
      final products = <String, ProductRow>{};
      for (final id in needed.keys) {
        final p = await (_db.select(_db.products)
              ..where((t) =>
                  t.id.equals(id) &
                  t.businessId.equals(_businessId) &
                  t.archivedAt.isNull()))
            .getSingleOrNull();
        if (p == null) throw const AppException('পণ্যটি পাওয়া যায়নি।');
        products[id] = p;
        final stock = await _stockOf(id);
        if (stock < needed[id]!) {
          throw AppException(
              '"${p.name}"-এর স্টক যথেষ্ট নেই (আছে: ${formatQuantity(stock)})।');
        }
      }

      final items = <SaleItemsCompanion>[];
      var total = 0;
      for (final l in lines) {
        final p = products[l.productId]!;
        final line = saleLineTotal(l.unitPricePaisa, l.qtyMilli);
        final cost = saleLineTotal(p.costPricePaisa, l.qtyMilli);
        total += line;
        items.add(SaleItemsCompanion.insert(
          id: _uuid.v4(),
          businessId: _businessId,
          saleId: saleId,
          productId: l.productId,
          productName: p.name,
          qtyMilli: l.qtyMilli,
          unitPricePaisa: l.unitPricePaisa,
          linePaisa: line,
          lineCostPaisa: cost,
        ));
      }

      if (paidPaisa < 0 || paidPaisa > total) {
        throw const AppException('পরিশোধের অঙ্ক শূন্য থেকে মোট টাকার মধ্যে হতে হবে।');
      }
      final due = total - paidPaisa;
      String? partyName;
      if (partyId != null) {
        final party = await (_db.select(_db.parties)
              ..where((t) =>
                  t.id.equals(partyId) &
                  t.businessId.equals(_businessId) &
                  t.kind.equals(PartyKind.customer.code) &
                  t.archivedAt.isNull()))
            .getSingleOrNull();
        if (party == null) throw const AppException('কাস্টমার পাওয়া যায়নি।');
        partyName = party.name;
      } else if (due > 0) {
        throw const AppException('বাকিতে বিক্রির জন্য কাস্টমার বাছাই করুন।');
      }

      await _db.into(_db.sales).insert(SalesCompanion.insert(
            id: saleId,
            businessId: _businessId,
            partyId: Value(partyId),
            totalPaisa: total,
            paidPaisa: paidPaisa,
            status: SaleStatus.confirmed.code,
            note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
            createdAt: at,
          ));
      await _db.batch((b) => b.insertAll(_db.saleItems, items));

      for (final l in lines) {
        await _db.into(_db.stockMovements).insert(StockMovementsCompanion.insert(
              id: _uuid.v4(),
              businessId: _businessId,
              productId: l.productId,
              kind: StockMovementKind.sale.code,
              deltaMilli: -l.qtyMilli,
              reason: const Value('বিক্রি'),
              createdAt: at,
            ));
      }
      if (paidPaisa > 0) {
        await _cash(CashKinds.sale, paidPaisa, saleId, at);
      }
      if (due > 0) {
        await _partyEntry(partyId!, PartyEntryKind.sale, due, 'বিক্রি', at);
      }

      return Sale(
        id: saleId,
        partyId: partyId,
        partyName: partyName,
        totalPaisa: total,
        paidPaisa: paidPaisa,
        status: SaleStatus.confirmed,
        createdAt: at,
      );
    });
  }

  @override
  Future<void> cancelSale(String id, {required String reason}) async {
    if (reason.trim().isEmpty) {
      throw const AppException('বাতিলের কারণ লিখুন।');
    }
    final at = _now();
    await _db.transaction(() async {
      final sale = await (_db.select(_db.sales)
            ..where((t) => t.id.equals(id) & t.businessId.equals(_businessId)))
          .getSingleOrNull();
      if (sale == null) throw const AppException('বিক্রিটি পাওয়া যায়নি।');
      if (sale.status != SaleStatus.confirmed.code) {
        throw const AppException('এই বিক্রি আগেই বাতিল হয়েছে।');
      }
      final items = await (_db.select(_db.saleItems)
            ..where((t) => t.saleId.equals(id)))
          .get();

      await (_db.update(_db.sales)..where((t) => t.id.equals(id))).write(
        SalesCompanion(
          status: Value(SaleStatus.cancelled.code),
          cancelledAt: Value(at),
          cancelReason: Value(reason.trim()),
        ),
      );
      for (final it in items) {
        await _db.into(_db.stockMovements).insert(StockMovementsCompanion.insert(
              id: _uuid.v4(),
              businessId: _businessId,
              productId: it.productId,
              kind: StockMovementKind.saleCancel.code,
              deltaMilli: it.qtyMilli,
              reason: const Value('বিক্রি বাতিল'),
              createdAt: at,
            ));
      }
      if (sale.paidPaisa > 0) {
        await _cash(CashKinds.saleCancel, -sale.paidPaisa, id, at);
      }
      final due = sale.totalPaisa - sale.paidPaisa;
      if (due > 0 && sale.partyId != null) {
        await _partyEntry(sale.partyId!, PartyEntryKind.saleCancel, -due,
            'বিক্রি বাতিল: ${reason.trim()}', at);
      }
    });
  }

  Future<int> _stockOf(String productId) async {
    final sum = _db.stockMovements.deltaMilli.sum();
    final q = _db.selectOnly(_db.stockMovements)
      ..addColumns([sum])
      ..where(_db.stockMovements.productId.equals(productId) &
          _db.stockMovements.businessId.equals(_businessId));
    return (await q.getSingle()).read(sum) ?? 0;
  }

  Future<void> _cash(String kind, int delta, String refId, DateTime at) =>
      _db.into(_db.cashEntries).insert(CashEntriesCompanion.insert(
            id: _uuid.v4(),
            businessId: _businessId,
            kind: kind,
            deltaPaisa: delta,
            refId: Value(refId),
            createdAt: at,
          ));

  Future<void> _partyEntry(String partyId, PartyEntryKind kind, int delta,
          String note, DateTime at) =>
      _db.into(_db.partyEntries).insert(PartyEntriesCompanion.insert(
            id: _uuid.v4(),
            businessId: _businessId,
            partyId: partyId,
            kind: kind.code,
            deltaPaisa: delta,
            note: Value(note),
            createdAt: at,
          ));

  Sale _toSale(SaleRow r, String? partyName, [List<SaleItem> items = const []]) =>
      Sale(
        id: r.id,
        partyId: r.partyId,
        partyName: partyName,
        totalPaisa: r.totalPaisa,
        paidPaisa: r.paidPaisa,
        status: SaleStatus.fromCode(r.status),
        note: r.note,
        createdAt: r.createdAt,
        cancelledAt: r.cancelledAt,
        cancelReason: r.cancelReason,
        items: items,
      );

  @override
  Stream<List<Sale>> watchRecent({int? limit}) {
    final q = _db.select(_db.sales).join([
      leftOuterJoin(_db.parties, _db.parties.id.equalsExp(_db.sales.partyId)),
    ])
      ..where(_db.sales.businessId.equals(_businessId))
      ..orderBy([OrderingTerm.desc(_db.sales.createdAt)]);
    if (limit != null) q.limit(limit);
    return q.watch().map((rows) => [
          for (final r in rows)
            _toSale(r.readTable(_db.sales), r.readTableOrNull(_db.parties)?.name),
        ]);
  }

  @override
  Stream<Sale?> watchSale(String id) {
    final q = _db.select(_db.sales).join([
      leftOuterJoin(_db.parties, _db.parties.id.equalsExp(_db.sales.partyId)),
    ])
      ..where(_db.sales.id.equals(id) & _db.sales.businessId.equals(_businessId));
    return q.watchSingleOrNull().asyncMap((r) async {
      if (r == null) return null;
      final rows = await (_db.select(_db.saleItems)
            ..where((t) => t.saleId.equals(id)))
          .get();
      return _toSale(r.readTable(_db.sales), r.readTableOrNull(_db.parties)?.name, [
        for (final i in rows)
          SaleItem(
            productId: i.productId,
            productName: i.productName,
            qtyMilli: i.qtyMilli,
            unitPricePaisa: i.unitPricePaisa,
            linePaisa: i.linePaisa,
            lineCostPaisa: i.lineCostPaisa,
          ),
      ]);
    });
  }

  @override
  Stream<SalesToday> watchToday() {
    final n = _now();
    final start = DateTime(n.year, n.month, n.day);
    final q = _db.select(_db.sales).join([
      innerJoin(_db.saleItems, _db.saleItems.saleId.equalsExp(_db.sales.id)),
    ])
      ..where(_db.sales.businessId.equals(_businessId) &
          _db.sales.status.equals(SaleStatus.confirmed.code) &
          _db.sales.createdAt.isBiggerOrEqualValue(start));
    return q.watch().map((rows) {
      final saleIds = <String>{};
      var total = 0;
      var profit = 0;
      for (final r in rows) {
        final s = r.readTable(_db.sales);
        final i = r.readTable(_db.saleItems);
        if (saleIds.add(s.id)) total += s.totalPaisa;
        profit += i.linePaisa - i.lineCostPaisa;
      }
      return SalesToday(
          salesPaisa: total, profitPaisa: profit, count: saleIds.length);
    });
  }
}
