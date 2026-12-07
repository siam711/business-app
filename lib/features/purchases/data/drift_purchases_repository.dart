import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../cash/data/cash_tables.dart';
import '../../parties/domain/party.dart';
import '../../products/domain/product.dart';
import '../../sales/domain/sale.dart' show saleLineTotal;
import '../domain/purchase.dart';
import '../domain/purchases_repository.dart';

class DriftPurchasesRepository implements PurchasesRepository {
  DriftPurchasesRepository(this._db, this._businessId,
      {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final String _businessId;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<Purchase> confirmPurchase({
    String? partyId,
    required List<PurchaseLineInput> lines,
    required int paidPaisa,
    String? note,
  }) async {
    if (lines.isEmpty) throw const AppException('কমপক্ষে একটি পণ্য যোগ করুন।');
    for (final l in lines) {
      if (l.qtyMilli <= 0) {
        throw const AppException('পরিমাণ শূন্যের বেশি হতে হবে।');
      }
      if (l.unitCostPaisa < 0) {
        throw const AppException('দাম ঋণাত্মক হতে পারে না।');
      }
    }
    final id = _uuid.v4();
    final at = _now();

    return _db.transaction(() async {
      final names = <String, String>{};
      final items = <PurchaseItemsCompanion>[];
      var total = 0;
      for (final l in lines) {
        final p = await (_db.select(_db.products)
              ..where((t) =>
                  t.id.equals(l.productId) &
                  t.businessId.equals(_businessId) &
                  t.archivedAt.isNull()))
            .getSingleOrNull();
        if (p == null) throw const AppException('পণ্যটি পাওয়া যায়নি।');
        names[l.productId] = p.name;
        final line = saleLineTotal(l.unitCostPaisa, l.qtyMilli);
        total += line;
        items.add(PurchaseItemsCompanion.insert(
          id: _uuid.v4(),
          businessId: _businessId,
          purchaseId: id,
          productId: l.productId,
          productName: p.name,
          qtyMilli: l.qtyMilli,
          unitCostPaisa: l.unitCostPaisa,
          linePaisa: line,
        ));
      }
      if (paidPaisa < 0 || paidPaisa > total) {
        throw const AppException('দেওয়া টাকা শূন্য থেকে মোট টাকার মধ্যে হতে হবে।');
      }
      final due = total - paidPaisa;

      String? partyName;
      if (partyId != null) {
        final party = await (_db.select(_db.parties)
              ..where((t) =>
                  t.id.equals(partyId) &
                  t.businessId.equals(_businessId) &
                  t.kind.equals(PartyKind.supplier.code) &
                  t.archivedAt.isNull()))
            .getSingleOrNull();
        if (party == null) throw const AppException('সাপ্লায়ার পাওয়া যায়নি।');
        partyName = party.name;
      } else if (due > 0) {
        throw const AppException('বাকিতে কেনার জন্য সাপ্লায়ার বাছাই করুন।');
      }

      await _db.into(_db.purchases).insert(PurchasesCompanion.insert(
            id: id,
            businessId: _businessId,
            partyId: Value(partyId),
            totalPaisa: total,
            paidPaisa: paidPaisa,
            status: PurchaseStatus.confirmed.code,
            note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
            createdAt: at,
          ));
      await _db.batch((b) => b.insertAll(_db.purchaseItems, items));

      for (final l in lines) {
        await _db.into(_db.stockMovements).insert(StockMovementsCompanion.insert(
              id: _uuid.v4(),
              businessId: _businessId,
              productId: l.productId,
              kind: StockMovementKind.purchase.code,
              deltaMilli: l.qtyMilli,
              reason: const Value('কেনা'),
              createdAt: at,
            ));
        // সর্বশেষ কেনা-দামই এখন থেকে পণ্যের কেনা-দাম
        await (_db.update(_db.products)
              ..where((t) =>
                  t.id.equals(l.productId) & t.businessId.equals(_businessId)))
            .write(ProductsCompanion(
          costPricePaisa: Value(l.unitCostPaisa),
          updatedAt: Value(at),
        ));
      }
      if (paidPaisa > 0) {
        await _cash(CashKinds.purchase, -paidPaisa, id, at);
      }
      if (due > 0) {
        await _partyEntry(partyId!, PartyEntryKind.purchase, due, 'কেনা', at);
      }
      return Purchase(
        id: id,
        partyId: partyId,
        partyName: partyName,
        totalPaisa: total,
        paidPaisa: paidPaisa,
        status: PurchaseStatus.confirmed,
        createdAt: at,
      );
    });
  }

  @override
  Future<void> cancelPurchase(String id, {required String reason}) async {
    if (reason.trim().isEmpty) {
      throw const AppException('বাতিলের কারণ লিখুন।');
    }
    final at = _now();
    await _db.transaction(() async {
      final p = await (_db.select(_db.purchases)
            ..where((t) => t.id.equals(id) & t.businessId.equals(_businessId)))
          .getSingleOrNull();
      if (p == null) throw const AppException('কেনাটি পাওয়া যায়নি।');
      if (p.status != PurchaseStatus.confirmed.code) {
        throw const AppException('এই কেনা আগেই বাতিল হয়েছে।');
      }
      final items = await (_db.select(_db.purchaseItems)
            ..where((t) => t.purchaseId.equals(id)))
          .get();

      // মাল বিক্রি হয়ে গিয়ে থাকলে স্টক ঋণাত্মক হবে, তাই আটকাই
      final need = <String, int>{};
      for (final i in items) {
        need[i.productId] = (need[i.productId] ?? 0) + i.qtyMilli;
      }
      for (final e in need.entries) {
        final stock = await _stockOf(e.key);
        if (stock < e.value) {
          final name = items.firstWhere((i) => i.productId == e.key).productName;
          throw AppException(
              '"$name"-এর কিছু মাল বিক্রি হয়ে গেছে (স্টক ${formatQuantity(stock)}), তাই কেনা বাতিল করা যাবে না।');
        }
      }

      await (_db.update(_db.purchases)..where((t) => t.id.equals(id))).write(
        PurchasesCompanion(
          status: Value(PurchaseStatus.cancelled.code),
          cancelledAt: Value(at),
          cancelReason: Value(reason.trim()),
        ),
      );
      for (final i in items) {
        await _db.into(_db.stockMovements).insert(StockMovementsCompanion.insert(
              id: _uuid.v4(),
              businessId: _businessId,
              productId: i.productId,
              kind: StockMovementKind.purchaseCancel.code,
              deltaMilli: -i.qtyMilli,
              reason: const Value('কেনা বাতিল'),
              createdAt: at,
            ));
      }
      if (p.paidPaisa > 0) {
        await _cash(CashKinds.purchaseCancel, p.paidPaisa, id, at);
      }
      final due = p.totalPaisa - p.paidPaisa;
      if (due > 0 && p.partyId != null) {
        await _partyEntry(p.partyId!, PartyEntryKind.purchaseCancel, -due,
            'কেনা বাতিল: ${reason.trim()}', at);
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

  Purchase _toPurchase(PurchaseRow r, String? partyName,
          [List<PurchaseItem> items = const []]) =>
      Purchase(
        id: r.id,
        partyId: r.partyId,
        partyName: partyName,
        totalPaisa: r.totalPaisa,
        paidPaisa: r.paidPaisa,
        status: PurchaseStatus.fromCode(r.status),
        note: r.note,
        createdAt: r.createdAt,
        cancelledAt: r.cancelledAt,
        cancelReason: r.cancelReason,
        items: items,
      );

  @override
  Stream<List<Purchase>> watchRecent({int? limit}) {
    final q = _db.select(_db.purchases).join([
      leftOuterJoin(
          _db.parties, _db.parties.id.equalsExp(_db.purchases.partyId)),
    ])
      ..where(_db.purchases.businessId.equals(_businessId))
      ..orderBy([OrderingTerm.desc(_db.purchases.createdAt)]);
    if (limit != null) q.limit(limit);
    return q.watch().map((rows) => [
          for (final r in rows)
            _toPurchase(
                r.readTable(_db.purchases), r.readTableOrNull(_db.parties)?.name),
        ]);
  }

  @override
  Stream<Purchase?> watchPurchase(String id) {
    final q = _db.select(_db.purchases).join([
      leftOuterJoin(
          _db.parties, _db.parties.id.equalsExp(_db.purchases.partyId)),
    ])
      ..where(_db.purchases.id.equals(id) &
          _db.purchases.businessId.equals(_businessId));
    return q.watchSingleOrNull().asyncMap((r) async {
      if (r == null) return null;
      final rows = await (_db.select(_db.purchaseItems)
            ..where((t) => t.purchaseId.equals(id)))
          .get();
      return _toPurchase(
          r.readTable(_db.purchases), r.readTableOrNull(_db.parties)?.name, [
        for (final i in rows)
          PurchaseItem(
            productId: i.productId,
            productName: i.productName,
            qtyMilli: i.qtyMilli,
            unitCostPaisa: i.unitCostPaisa,
            linePaisa: i.linePaisa,
          ),
      ]);
    });
  }
}
