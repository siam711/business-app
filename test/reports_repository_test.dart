import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/features/cash/data/drift_cash_repository.dart';
import 'package:business_app/features/cash/domain/cash_txn.dart';
import 'package:business_app/features/parties/data/drift_party_repository.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/plan/data/drift_plan_repository.dart';
import 'package:business_app/features/plan/domain/plan.dart';
import 'package:business_app/features/products/data/drift_product_repository.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/purchases/data/drift_purchases_repository.dart';
import 'package:business_app/features/purchases/domain/purchase.dart';
import 'package:business_app/features/reports/data/drift_reports_repository.dart';
import 'package:business_app/features/reports/domain/report.dart';
import 'package:business_app/features/sales/data/drift_sales_repository.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DateTime clock;
  late DriftSalesRepository sales;
  late DriftPurchasesRepository buys;
  late DriftCashRepository cash;
  late DriftProductRepository products;
  late DriftReportsRepository reports;
  late Product rice; // বিক্রি ১২০, কেনা ১০০, স্টক ১০ কেজি
  late Product oil; // স্টক ৫, কখনো বিক্রি হয় না

  final d1 = DateTime(2026, 12, 6, 10);
  final d2 = DateTime(2026, 12, 7, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = d1;
    DateTime now() => clock;
    sales = DriftSalesRepository(db, 'b1', now: now);
    buys = DriftPurchasesRepository(db, 'b1', now: now);
    cash = DriftCashRepository(db, 'b1', now: now);
    products = DriftProductRepository(db, 'b1');
    reports = DriftReportsRepository(db, 'b1');
    rice = await products.add(
        name: 'চাল',
        unit: ProductUnit.kg,
        salePricePaisa: 12000,
        costPricePaisa: 10000,
        openingStockMilli: 10000);
    oil = await products.add(
        name: 'তেল',
        unit: ProductUnit.litre,
        salePricePaisa: 20000,
        costPricePaisa: 18000,
        openingStockMilli: 5000);
  });
  tearDown(() => db.close());

  SaleLineInput line(int qty) => SaleLineInput(
      productId: rice.id, qtyMilli: qty, unitPricePaisa: 12000);

  Future<List<DayReport>> days() => reports
      .watchDays(from: DateTime(2026, 12, 5), to: DateTime(2026, 12, 7))
      .first;

  test('প্রতিদিনের সারি থাকে, লেনদেন না থাকলে শূন্য', () async {
    final r = await days();
    expect(r.map((d) => d.day.day), [5, 6, 7]);
    expect(r.every((d) => d.salesPaisa == 0 && d.netProfitPaisa == 0), isTrue);
  });

  test('বিক্রি, লাভ (কেনা-দাম ও খরচ বাদে), কেনা, জমা — দিন অনুযায়ী', () async {
    await sales.confirmSale(lines: [line(2000)], paidPaisa: 24000); // ২ কেজি
    await cash.addExpense(amountPaisa: 3000, category: ExpenseCategory.food);
    await cash.addDeposit(amountPaisa: 50000);
    clock = d2;
    await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    await buys.confirmPurchase(
        lines: [PurchaseLineInput(productId: rice.id, qtyMilli: 3000, unitCostPaisa: 10000)],
        paidPaisa: 30000);

    final r = await days();
    final a = r[1], b = r[2];
    expect(a.salesPaisa, 24000);
    expect(a.salesCount, 1);
    expect(a.grossProfitPaisa, 4000); // ২৪০ − ২×১০০
    expect(a.expensesPaisa, 3000);
    expect(a.netProfitPaisa, 1000);
    expect(a.depositsPaisa, 50000);
    expect(b.salesPaisa, 12000);
    expect(b.purchasesPaisa, 30000);
    expect(ReportTotals(r).sales, 36000);
  });

  test('বাতিল বিক্রি ও বাতিল খরচ হিসাবে ধরা হয় না', () async {
    final s = await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    await sales.cancelSale(s.id, reason: 'ভুল');
    await cash.addExpense(amountPaisa: 5000, category: ExpenseCategory.rent);
    final tx = (await cash.watchTransactions().first).single;
    await cash.reverse(tx.id, reason: 'ভুল');

    final a = (await days())[1];
    expect(a.salesPaisa, 0);
    expect(a.salesCount, 0);
    expect(a.expensesPaisa, 0);
    expect(a.netProfitPaisa, 0);
  });

  test('বাকিতে বিক্রিও বিক্রির মোটে ধরা হয়', () async {
    final c = await DriftPartyRepository(db, 'b1')
        .add(kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 0);
    await sales.confirmSale(partyId: c.id, lines: [line(1000)], paidPaisa: 0);
    expect((await days())[1].salesPaisa, 12000);
  });

  test('অন্য ব্যবসার তথ্য মেশে না', () async {
    await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    final other = DriftReportsRepository(db, 'b2');
    final r = await other
        .watchDays(from: DateTime(2026, 12, 6), to: DateTime(2026, 12, 6))
        .first;
    expect(r.single.salesPaisa, 0);
    expect(await other.watchProductStats(since: DateTime(2026, 11, 1)).first, isEmpty);
  });

  test('জনপ্রিয় ও কম বিক্রি পণ্য', () async {
    await sales.confirmSale(lines: [line(3000)], paidPaisa: 36000);
    final stats = await reports.watchProductStats(since: DateTime(2026, 11, 1)).first;
    final popular = popularProducts(stats);
    expect(popular.map((p) => p.name), ['চাল']); // তেল বিক্রি হয়নি
    expect(popular.single.soldQtyMilli, 3000);
    expect(popular.single.soldPaisa, 36000);
    final slow = slowProducts(stats);
    expect(slow.first.name, 'তেল'); // বিক্রি ০, স্টক আছে
    expect(slow.first.stockMilli, 5000);
    expect(oil.id, slow.first.productId);
  });

  test('সময়ের আগের বিক্রি পণ্য-পরিসংখ্যানে আসে না', () async {
    await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    final stats = await reports.watchProductStats(since: DateTime(2026, 12, 7)).first;
    expect(popularProducts(stats), isEmpty);
  });

  test('perDayNeeded', () {
    expect(perDayNeeded(targetPaisa: 100000, achievedPaisa: 40000, daysLeftIncludingToday: 3), 20000);
    expect(perDayNeeded(targetPaisa: 100, achievedPaisa: 0, daysLeftIncludingToday: 3), 34);
    expect(perDayNeeded(targetPaisa: 100, achievedPaisa: 100, daysLeftIncludingToday: 3), 0);
    expect(perDayNeeded(targetPaisa: 100, achievedPaisa: 0, daysLeftIncludingToday: 0), 0);
  });

  test('পরিকল্পনা সংরক্ষণ ও আলাদা ব্যবসা', () async {
    final p = DriftPlanRepository(db, 'b1');
    expect((await p.load()).salesTargetPaisa, isNull);
    await p.save(const Plan(salesTargetPaisa: 5000000, profitTargetPaisa: null));
    final got = await p.load();
    expect(got.salesTargetPaisa, 5000000);
    expect(got.profitTargetPaisa, isNull);
    expect((await DriftPlanRepository(db, 'b2').load()).salesTargetPaisa, isNull);
  });
}
