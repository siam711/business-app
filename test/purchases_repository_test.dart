import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/cash/data/drift_cash_repository.dart';
import 'package:business_app/features/parties/data/drift_party_repository.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/products/data/drift_product_repository.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/purchases/data/drift_purchases_repository.dart';
import 'package:business_app/features/purchases/domain/purchase.dart';
import 'package:business_app/features/sales/data/drift_sales_repository.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftPurchasesRepository buys;
  late DriftSalesRepository sells;
  late DriftProductRepository products;
  late DriftPartyRepository parties;
  late DriftCashRepository cash;
  late Product rice; // কেনা ১০০, স্টক ২ কেজি
  late Party karim; // সাপ্লায়ার
  late Party rahim; // কাস্টমার

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    buys = DriftPurchasesRepository(db, 'b1');
    sells = DriftSalesRepository(db, 'b1');
    products = DriftProductRepository(db, 'b1');
    parties = DriftPartyRepository(db, 'b1');
    cash = DriftCashRepository(db, 'b1');
    rice = await products.add(
      name: 'চাল',
      unit: ProductUnit.kg,
      salePricePaisa: 12000,
      costPricePaisa: 10000,
      openingStockMilli: 2000,
    );
    karim = await parties.add(
        kind: PartyKind.supplier, name: 'করিম', openingBalancePaisa: 0);
    rahim = await parties.add(
        kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 0);
  });
  tearDown(() => db.close());

  PurchaseLineInput line(int qty, {int cost = 10500}) => PurchaseLineInput(
      productId: rice.id, qtyMilli: qty, unitCostPaisa: cost);

  Future<Product> product() async =>
      (await products.watchAll().first).single;
  Future<int> cashNow() => cash.watchBalance().first;
  Future<int> owe() async =>
      (await parties.watchAll(PartyKind.supplier).first).single.balancePaisa;

  test('নগদে কেনা: স্টক বাড়ে, নগদ কমে, দেনা হয় না, কেনা-দাম আপডেট', () async {
    await buys.confirmPurchase(lines: [line(5000)], paidPaisa: 52500);
    final p = await product();
    expect(p.stockMilli, 7000);
    expect(p.costPricePaisa, 10500);
    expect(await cashNow(), -52500);
    expect(await owe(), 0);
  });

  test('বাকিতে কেনা: নগদ কমে না, সাপ্লায়ারের দেনা বাড়ে', () async {
    await buys.confirmPurchase(
        partyId: karim.id, lines: [line(4000)], paidPaisa: 0);
    expect(await cashNow(), 0);
    expect(await owe(), 42000);
    expect((await product()).stockMilli, 6000);
  });

  test('আংশিক দেওয়া: নগদে শুধু দেওয়া অংশ, বাকিটা দেনায়', () async {
    await buys.confirmPurchase(
        partyId: karim.id, lines: [line(4000)], paidPaisa: 20000);
    expect(await cashNow(), -20000);
    expect(await owe(), 22000);
  });

  test('দেনা শোধ করলে নগদ কমে', () async {
    await buys.confirmPurchase(
        partyId: karim.id, lines: [line(4000)], paidPaisa: 0);
    await parties.recordPayment(karim.id, amountPaisa: 12000);
    expect(await owe(), 30000);
    expect(await cashNow(), -12000);
  });

  test('ভুল তথ্যে কিছুই সংরক্ষণ হয় না', () async {
    Future<void> bad(Future<void> f) =>
        expectLater(f, throwsA(isA<AppException>()));
    await bad(buys.confirmPurchase(lines: [], paidPaisa: 0));
    await bad(buys.confirmPurchase(lines: [line(0)], paidPaisa: 0));
    await bad(buys.confirmPurchase(lines: [line(1000)], paidPaisa: 100)); // বাকি, সাপ্লায়ার নেই
    await bad(buys.confirmPurchase(lines: [line(1000)], paidPaisa: 99999));
    await bad(buys.confirmPurchase(
        partyId: rahim.id, lines: [line(1000)], paidPaisa: 10500)); // কাস্টমার সাপ্লায়ার নয়
    expect((await product()).stockMilli, 2000);
    expect((await product()).costPricePaisa, 10000);
    expect(await cashNow(), 0);
    expect(await buys.watchRecent().first, isEmpty);
  });

  test('বাতিল: স্টক, নগদ ও দেনা ফেরে; দুইবার নয়', () async {
    final b = await buys.confirmPurchase(
        partyId: karim.id, lines: [line(4000)], paidPaisa: 20000);
    await expectLater(buys.cancelPurchase(b.id, reason: ' '),
        throwsA(isA<AppException>()));
    await buys.cancelPurchase(b.id, reason: 'ভুল এন্ট্রি');
    expect((await product()).stockMilli, 2000);
    expect(await cashNow(), 0);
    expect(await owe(), 0);
    final saved = (await buys.watchPurchase(b.id).first)!;
    expect(saved.isCancelled, isTrue);
    expect(saved.items.single.productName, 'চাল');
    await expectLater(buys.cancelPurchase(b.id, reason: 'আবার'),
        throwsA(isA<AppException>()));
  });

  test('কেনা মাল বিক্রি হয়ে গেলে কেনা বাতিল হয় না', () async {
    final b = await buys.confirmPurchase(lines: [line(1000)], paidPaisa: 10500);
    await sells.confirmSale(
        lines: [
          SaleLineInput(
              productId: rice.id, qtyMilli: 2500, unitPricePaisa: 12000)
        ],
        paidPaisa: 30000);
    // স্টক এখন ০.৫ কেজি; কেনা ১ কেজি বাতিল করলে ঋণাত্মক হবে
    await expectLater(buys.cancelPurchase(b.id, reason: 'ভুল'),
        throwsA(isA<AppException>()));
    expect((await product()).stockMilli, 500);
  });

  test('নতুন কেনা-দামে পরের বিক্রির লাভ হিসাব হয়, পুরোনো বিক্রির নয়', () async {
    await sells.confirmSale(
        lines: [SaleLineInput(productId: rice.id, qtyMilli: 1000, unitPricePaisa: 12000)],
        paidPaisa: 12000); // কেনা-দাম ১০০ → লাভ ২০
    await buys.confirmPurchase(lines: [line(5000, cost: 11000)], paidPaisa: 55000);
    await sells.confirmSale(
        lines: [SaleLineInput(productId: rice.id, qtyMilli: 1000, unitPricePaisa: 12000)],
        paidPaisa: 12000); // কেনা-দাম ১১০ → লাভ ১০
    expect((await sells.watchToday().first).profitPaisa, 3000);
  });

  test('অন্য ব্যবসার কেনা দেখা যায় না', () async {
    await buys.confirmPurchase(lines: [line(1000)], paidPaisa: 10500);
    final other = DriftPurchasesRepository(db, 'b2');
    expect(await other.watchRecent().first, isEmpty);
    await expectLater(other.confirmPurchase(lines: [line(1000)], paidPaisa: 0),
        throwsA(isA<AppException>()));
  });
}
