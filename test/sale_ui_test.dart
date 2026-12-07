import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/products/application/product_providers.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/sales/application/sales_providers.dart';
import 'package:business_app/features/sales/presentation/sale_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_party_repository.dart';
import 'fakes/fake_product_repository.dart';
import 'fakes/fake_sales_cash.dart';

void main() {
  late FakeSalesRepository sales;
  late FakePartyRepository parties;
  late FakeProductRepository products;

  setUp(() async {
    sales = FakeSalesRepository();
    parties = FakePartyRepository();
    products = FakeProductRepository();
    await products.add(
      name: 'চাল',
      unit: ProductUnit.kg,
      salePricePaisa: 12000,
      costPricePaisa: 10000,
      openingStockMilli: 10000,
    );
    await parties.add(
        kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 0);
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        salesRepositoryProvider.overrideWithValue(sales),
        partyRepositoryProvider.overrideWithValue(parties),
        productRepositoryProvider.overrideWithValue(products),
      ],
      child: const MaterialApp(home: SaleScreen()),
    ));
    await t.pumpAndSettle();
  }

  Future<void> addRice(WidgetTester t) async {
    await t.tap(find.text('পণ্য যোগ করুন'));
    await t.pumpAndSettle();
    await t.tap(find.text('চাল'));
    await t.pumpAndSettle();
  }

  testWidgets('পণ্য ছাড়া নিশ্চিত করা যায় না; পণ্য যোগে মোট ও নগদ বসে', (t) async {
    await open(t);
    expect(
        t.widget<FilledButton>(find.widgetWithText(FilledButton, 'বিক্রি নিশ্চিত করুন')).onPressed,
        isNull);
    await addRice(t);
    expect(find.text('মোট ৳১২০.০০'), findsOneWidget);
    expect(sales.confirmed, isEmpty);
  });

  testWidgets('নগদ বিক্রি: নিশ্চিতকরণ ডায়ালগের পরে তবেই সংরক্ষণ', (t) async {
    await open(t);
    await addRice(t);
    await t.tap(find.widgetWithText(FilledButton, 'বিক্রি নিশ্চিত করুন'));
    await t.pumpAndSettle();
    expect(sales.confirmed, isEmpty); // এখনো ডায়ালগ
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('নিশ্চিত করুন')));
    await t.pumpAndSettle();
    expect(sales.confirmed.single.paid, 12000);
    expect(sales.confirmed.single.partyId, isNull);
  });

  testWidgets('কম পরিশোধে কাস্টমার ছাড়া আটকায়, বাছলে চলে', (t) async {
    await open(t);
    await addRice(t);
    await t.enterText(find.widgetWithText(TextField, 'এখন কত টাকা পেলেন (নগদ)'), '২০');
    await t.pump();
    expect(find.text('বাকিতে বিক্রির জন্য কাস্টমার বাছাই করুন'), findsOneWidget);
    expect(
        t.widget<FilledButton>(find.widgetWithText(FilledButton, 'বিক্রি নিশ্চিত করুন')).onPressed,
        isNull);
    await t.ensureVisible(find.text('নগদ ক্রেতা'));
    await t.pumpAndSettle();
    await t.tap(find.text('নগদ ক্রেতা'));
    await t.pumpAndSettle();
    await t.tap(find.text('রহিম'));
    await t.pumpAndSettle();
    expect(find.text('বাকিতে বিক্রির জন্য কাস্টমার বাছাই করুন'), findsNothing);
    await t.tap(find.widgetWithText(FilledButton, 'বিক্রি নিশ্চিত করুন'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('নিশ্চিত করুন')));
    await t.pumpAndSettle();
    expect(sales.confirmed.single.paid, 2000);
    expect(sales.confirmed.single.partyId, isNotNull);
  });

  testWidgets('স্টকের বেশি পরিমাণ দিলে আটকায়', (t) async {
    await open(t);
    await addRice(t);
    await t.enterText(find.widgetWithText(TextField, 'পরিমাণ (কেজি)'), '১১');
    await t.pump();
    expect(find.textContaining('স্টক যথেষ্ট নেই'), findsOneWidget);
    expect(
        t.widget<FilledButton>(find.widgetWithText(FilledButton, 'বিক্রি নিশ্চিত করুন')).onPressed,
        isNull);
  });
}
