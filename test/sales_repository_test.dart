import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/cash/data/drift_cash_repository.dart';
import 'package:business_app/features/parties/data/drift_party_repository.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/products/data/drift_product_repository.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/sales/data/drift_sales_repository.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftSalesRepository sales;
  late DriftProductRepository products;
  late DriftPartyRepository parties;
  late DriftCashRepository cash;
  late Product rice; // বিক্রি ১২০ ৳, কেনা ১০০ ৳, স্টক ১০ কেজি
  late Party rahim;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    sales = DriftSalesRepository(db, 'b1');
    products = DriftProductRepository(db, 'b1');
    parties = DriftPartyRepository(db, 'b1');
    cash = DriftCashRepository(db, 'b1');
    rice = await products.add(
      name: 'চাল',
      unit: ProductUnit.kg,
      salePricePaisa: 12000,
      costPricePaisa: 10000,
      openingStockMilli: 10000,
    );
    rahim = await parties.add(
        kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 0);
  });
  tearDown(() => db.close());

  SaleLineInput line(int qtyMilli, {int price = 12000}) => SaleLineInput(
      productId: rice.id, qtyMilli: qtyMilli, unitPricePaisa: price);

  Future<int> stock() async =>
      (await products.watchAll().first).single.stockMilli;
  Future<int> cashNow() => cash.watchBalance().first;
  Future<int> due() async =>
      (await parties.watchAll(PartyKind.customer).first).single.balancePaisa;

  test('নগদ বিক্রি: স্টক কমে, নগদ বাড়ে, কাস্টমারের বাকি হয় না', () async {
    final s = await sales.confirmSale(lines: [line(2500)], paidPaisa: 30000);
    expect(s.totalPaisa, 30000); // ২.৫ × ১২০
    expect(await stock(), 7500);
    expect(await cashNow(), 30000);
    expect(await due(), 0);
  });

  test('বাকিতে বিক্রি: নগদ বাড়ে না, বাকি কাস্টমারের পাওনায় যায়', () async {
    await sales.confirmSale(
        partyId: rahim.id, lines: [line(1000)], paidPaisa: 0);
    expect(await cashNow(), 0); // বাকি নগদ নয়
    expect(await due(), 12000);
    expect(await stock(), 9000);
  });

  test('আংশিক পরিশোধ: নগদে শুধু পরিশোধিত অংশ, বাকিটা পাওনায়', () async {
    await sales.confirmSale(
        partyId: rahim.id, lines: [line(2000)], paidPaisa: 10000);
    expect(await cashNow(), 10000);
    expect(await due(), 14000);
  });

  test('আজকের বিক্রি ও লাভ আলাদা; বাকি বিক্রিও বিক্রিতে ধরা হয়', () async {
    await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    await sales.confirmSale(
        partyId: rahim.id, lines: [line(2000)], paidPaisa: 0);
    final t = await sales.watchToday().first;
    expect(t.count, 2);
    expect(t.salesPaisa, 36000);
    expect(t.profitPaisa, 6000); // ৩ কেজি × (১২০−১০০)
    expect(await cashNow(), 12000); // নগদ বিক্রির সমান নয়
  });

  test('কেনা-দাম পরে বদলালেও পুরোনো বিক্রির লাভ বদলায় না', () async {
    await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    await products.update(rice.id,
        name: 'চাল', salePricePaisa: 12000, costPricePaisa: 11500);
    expect((await sales.watchToday().first).profitPaisa, 2000);
  });

  test('ভুল তথ্যে কিছুই সংরক্ষণ হয় না', () async {
    Future<void> bad(Future<void> f) =>
        expectLater(f, throwsA(isA<AppException>()));
    await bad(sales.confirmSale(lines: [], paidPaisa: 0));
    await bad(sales.confirmSale(lines: [line(0)], paidPaisa: 0));
    await bad(sales.confirmSale(lines: [line(10001)], paidPaisa: 0)); // স্টক বেশি
    await bad(sales.confirmSale(lines: [line(1000)], paidPaisa: 100)); // বাকি, কাস্টমার নেই
    await bad(sales.confirmSale(lines: [line(1000)], paidPaisa: 13000)); // বেশি পরিশোধ
    await bad(sales.confirmSale(
        partyId: 'nai', lines: [line(1000)], paidPaisa: 12000));
    expect(await stock(), 10000);
    expect(await cashNow(), 0);
    expect(await sales.watchRecent().first, isEmpty);
  });

  test('একই পণ্য দুই লাইনে দিলেও মোট স্টক ছাড়ানো যায় না', () async {
    await expectLater(
        sales.confirmSale(
            lines: [line(6000), line(5000)], paidPaisa: 0, partyId: rahim.id),
        throwsA(isA<AppException>()));
    expect(await stock(), 10000);
  });

  test('সরানো পণ্য বিক্রি হয় না', () async {
    await products.archive(rice.id);
    await expectLater(sales.confirmSale(lines: [line(1000)], paidPaisa: 12000),
        throwsA(isA<AppException>()));
  });

  test('বাতিল: স্টক, নগদ ও বাকি সব ফেরে; দুইবার বাতিল হয় না', () async {
    final s = await sales.confirmSale(
        partyId: rahim.id, lines: [line(2000)], paidPaisa: 10000);
    await expectLater(sales.cancelSale(s.id, reason: ' '),
        throwsA(isA<AppException>()));
    await sales.cancelSale(s.id, reason: 'ভুল এন্ট্রি');
    expect(await stock(), 10000);
    expect(await cashNow(), 0);
    expect(await due(), 0);
    final t = await sales.watchToday().first;
    expect(t.salesPaisa, 0);
    expect(t.profitPaisa, 0);
    final saved = (await sales.watchSale(s.id).first)!;
    expect(saved.isCancelled, isTrue);
    expect(saved.items.single.productName, 'চাল'); // ইতিহাস থাকে
    await expectLater(sales.cancelSale(s.id, reason: 'আবার'),
        throwsA(isA<AppException>()));
  });

  test('কাস্টমারের টাকা পেলে নগদ বাড়ে, সাপ্লায়ারকে দিলে কমে', () async {
    await sales.confirmSale(
        partyId: rahim.id, lines: [line(1000)], paidPaisa: 0);
    await parties.recordPayment(rahim.id, amountPaisa: 5000);
    expect(await cashNow(), 5000);
    final sup = await parties.add(
        kind: PartyKind.supplier, name: 'করিম', openingBalancePaisa: 3000);
    await parties.recordPayment(sup.id, amountPaisa: 2000);
    expect(await cashNow(), 3000);
  });

  test('অন্য ব্যবসার বিক্রি ও নগদ দেখা যায় না', () async {
    await sales.confirmSale(lines: [line(1000)], paidPaisa: 12000);
    final other = DriftSalesRepository(db, 'b2');
    expect(await other.watchRecent().first, isEmpty);
    expect((await other.watchToday().first).salesPaisa, 0);
    expect(await DriftCashRepository(db, 'b2').watchBalance().first, 0);
    await expectLater(other.confirmSale(lines: [line(1000)], paidPaisa: 12000),
        throwsA(isA<AppException>()));
  });

  test('লাইনের মোট কাছের পয়সায় গোল হয়', () {
    expect(saleLineTotal(333, 1500), 500); // ১.৫ × ৩.৩৩ = ৪.৯৯৫ → ৫.০০
    expect(saleLineTotal(12000, 2500), 30000);
  });
}
