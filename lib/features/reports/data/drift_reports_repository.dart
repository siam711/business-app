import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../cash/data/cash_tables.dart';
import '../../products/domain/product.dart';
import '../../sales/domain/sale.dart';
import '../domain/report.dart';
import '../domain/reports_repository.dart';

/// শুধু পড়ে; কোনো তথ্য বদলায় না। সব প্রশ্ন business_id দিয়ে সীমাবদ্ধ।
class DriftReportsRepository implements ReportsRepository {
  DriftReportsRepository(this._db, this._businessId);

  final AppDatabase _db;
  final String _businessId;

  Stream<void> get _changes => _db
      .customSelect('SELECT 1', readsFrom: {
        _db.sales,
        _db.saleItems,
        _db.purchases,
        _db.cashEntries,
        _db.products,
        _db.stockMovements,
      })
      .watch()
      .map((_) {});

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Stream<List<DayReport>> watchDays({
    required DateTime from,
    required DateTime to,
  }) =>
      _changes.asyncMap((_) => _days(_day(from), _day(to)));

  Future<List<DayReport>> _days(DateTime from, DateTime to) async {
    final end = DateTime(to.year, to.month, to.day + 1);
    final sales = <DateTime, int>{};
    final counts = <DateTime, int>{};
    final profit = <DateTime, int>{};
    final purchases = <DateTime, int>{};
    final expenses = <DateTime, int>{};
    final deposits = <DateTime, int>{};
    void add(Map<DateTime, int> m, DateTime at, int v) =>
        m[_day(at)] = (m[_day(at)] ?? 0) + v;

    final saleRows = await (_db.select(_db.sales)
          ..where((t) =>
              t.businessId.equals(_businessId) &
              t.status.equals(SaleStatus.confirmed.code) &
              t.createdAt.isBiggerOrEqualValue(from) &
              t.createdAt.isSmallerThanValue(end)))
        .get();
    for (final s in saleRows) {
      add(sales, s.createdAt, s.totalPaisa);
      add(counts, s.createdAt, 1);
      add(profit, s.createdAt, s.totalPaisa);
    }
    // কেনা-দাম বাদ দিয়ে লাভ
    final costQuery = _db.select(_db.saleItems).join([
      innerJoin(_db.sales, _db.sales.id.equalsExp(_db.saleItems.saleId)),
    ])
      ..where(_db.sales.businessId.equals(_businessId) &
          _db.sales.status.equals(SaleStatus.confirmed.code) &
          _db.sales.createdAt.isBiggerOrEqualValue(from) &
          _db.sales.createdAt.isSmallerThanValue(end));
    for (final r in await costQuery.get()) {
      add(profit, r.readTable(_db.sales).createdAt,
          -r.readTable(_db.saleItems).lineCostPaisa);
    }

    final purchaseRows = await (_db.select(_db.purchases)
          ..where((t) =>
              t.businessId.equals(_businessId) &
              t.status.equals('confirmed') &
              t.createdAt.isBiggerOrEqualValue(from) &
              t.createdAt.isSmallerThanValue(end)))
        .get();
    for (final p in purchaseRows) {
      add(purchases, p.createdAt, p.totalPaisa);
    }

    final reversed = {
      for (final r in await (_db.select(_db.cashEntries)
            ..where((t) =>
                t.businessId.equals(_businessId) &
                t.kind.equals(CashKinds.reversal)))
          .get())
        r.refId
    };
    final cashRows = await (_db.select(_db.cashEntries)
          ..where((t) =>
              t.businessId.equals(_businessId) &
              t.kind.isIn([CashKinds.deposit, CashKinds.expense]) &
              t.createdAt.isBiggerOrEqualValue(from) &
              t.createdAt.isSmallerThanValue(end)))
        .get();
    for (final c in cashRows) {
      if (reversed.contains(c.id)) continue;
      if (c.kind == CashKinds.expense) {
        add(expenses, c.createdAt, -c.deltaPaisa);
      } else {
        add(deposits, c.createdAt, c.deltaPaisa);
      }
    }

    final out = <DayReport>[];
    for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(DayReport(
        day: d,
        salesPaisa: sales[d] ?? 0,
        salesCount: counts[d] ?? 0,
        grossProfitPaisa: profit[d] ?? 0,
        purchasesPaisa: purchases[d] ?? 0,
        expensesPaisa: expenses[d] ?? 0,
        depositsPaisa: deposits[d] ?? 0,
      ));
    }
    return out;
  }

  @override
  Stream<List<ProductStat>> watchProductStats({required DateTime since}) =>
      _changes.asyncMap((_) => _stats(since));

  Future<List<ProductStat>> _stats(DateTime since) async {
    final products = await (_db.select(_db.products)
          ..where((t) =>
              t.businessId.equals(_businessId) & t.archivedAt.isNull()))
        .get();

    final stockSum = _db.stockMovements.deltaMilli.sum();
    final stockQ = _db.selectOnly(_db.stockMovements)
      ..addColumns([_db.stockMovements.productId, stockSum])
      ..where(_db.stockMovements.businessId.equals(_businessId))
      ..groupBy([_db.stockMovements.productId]);
    final stock = {
      for (final r in await stockQ.get())
        r.read(_db.stockMovements.productId)!: r.read(stockSum) ?? 0
    };

    final soldQ = _db.select(_db.saleItems).join([
      innerJoin(_db.sales, _db.sales.id.equalsExp(_db.saleItems.saleId)),
    ])
      ..where(_db.sales.businessId.equals(_businessId) &
          _db.sales.status.equals(SaleStatus.confirmed.code) &
          _db.sales.createdAt.isBiggerOrEqualValue(since));
    final qty = <String, int>{};
    final paisa = <String, int>{};
    for (final r in await soldQ.get()) {
      final it = r.readTable(_db.saleItems);
      qty[it.productId] = (qty[it.productId] ?? 0) + it.qtyMilli;
      paisa[it.productId] = (paisa[it.productId] ?? 0) + it.linePaisa;
    }

    return [
      for (final p in products)
        ProductStat(
          productId: p.id,
          name: p.name,
          unit: ProductUnit.fromCode(p.unit),
          soldQtyMilli: qty[p.id] ?? 0,
          soldPaisa: paisa[p.id] ?? 0,
          stockMilli: stock[p.id] ?? 0,
        ),
    ];
  }
}
