import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/products/application/product_providers.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/purchases/application/purchases_providers.dart';
import 'package:business_app/features/purchases/presentation/purchase_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_party_repository.dart';
import 'fakes/fake_product_repository.dart';
import 'fakes/fake_sales_cash.dart';

void main() {
  late FakePurchasesRepository buys;
  late FakePartyRepository parties;
  late FakeProductRepository products;

  setUp(() async {
    buys = FakePurchasesRepository();
    parties = FakePartyRepository();
    products = FakeProductRepository();
    await products.add(
      name: 'চাল',
      unit: ProductUnit.kg,
      salePricePaisa: 12000,
      costPricePaisa: 10000,
      openingStockMilli: 0, // স্টক শূন্য হলেও কেনা যায়
    );
    await parties.add(
        kind: PartyKind.supplier, name: 'করিম', openingBalancePaisa: 0);
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        purchasesRepositoryProvider.overrideWithValue(buys),
        partyRepositoryProvider.overrideWithValue(parties),
        productRepositoryProvider.overrideWithValue(products),
      ],
      child: const MaterialApp(home: PurchaseScreen()),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('পণ্য যোগ করুন'));
    await t.pumpAndSettle();
    await t.tap(find.text('চাল'));
    await t.pumpAndSettle();
  }

  FilledButton confirmButton(WidgetTester t) => t.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'কেনা নিশ্চিত করুন'));

  testWidgets('স্টক শূন্য পণ্যও কেনা যায়; কেনা-দাম আগে থেকে বসে', (t) async {
    await open(t);
    expect(find.text('মোট ৳১০০.০০'), findsOneWidget);
    expect(confirmButton(t).onPressed, isNotNull);
  });

  testWidgets('নগদে কেনা: নিশ্চিতকরণের পরে তবেই সংরক্ষণ', (t) async {
    await open(t);
    await t.tap(find.widgetWithText(FilledButton, 'কেনা নিশ্চিত করুন'));
    await t.pumpAndSettle();
    expect(buys.confirmed, isEmpty);
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('নিশ্চিত করুন')));
    await t.pumpAndSettle();
    expect(buys.confirmed.single.paid, 10000);
    expect(buys.confirmed.single.partyId, isNull);
  });

  testWidgets('কম দিলে সাপ্লায়ার ছাড়া আটকায়', (t) async {
    await open(t);
    await t.enterText(
        find.widgetWithText(TextField, 'এখন কত টাকা দিলেন (নগদ)'), '২০');
    await t.pump();
    expect(find.text('বাকিতে কেনার জন্য সাপ্লায়ার বাছাই করুন'), findsOneWidget);
    expect(confirmButton(t).onPressed, isNull);
    await t.ensureVisible(find.text('খোলা বাজার'));
    await t.pumpAndSettle();
    await t.tap(find.text('খোলা বাজার'));
    await t.pumpAndSettle();
    await t.tap(find.text('করিম'));
    await t.pumpAndSettle();
    expect(confirmButton(t).onPressed, isNotNull);
    await t.tap(find.widgetWithText(FilledButton, 'কেনা নিশ্চিত করুন'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('নিশ্চিত করুন')));
    await t.pumpAndSettle();
    expect(buys.confirmed.single.paid, 2000);
    expect(buys.confirmed.single.partyId, isNotNull);
  });
}
