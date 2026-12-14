import 'package:business_app/features/products/application/product_providers.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/products/presentation/products_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_product_repository.dart';

Widget _app(FakeProductRepository repo) => ProviderScope(
      overrides: [productRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: ProductsScreen()),
    );

void main() {
  test('স্টকের দাম: কেনা ও বিক্রয় দামে, মাইনাস স্টক ধরা হয় না', () {
    const a = Product(
        id: 'a', name: 'চাল', unit: ProductUnit.piece,
        salePricePaisa: 7000, costPricePaisa: 6000, stockMilli: 10000);
    const b = Product(
        id: 'b', name: 'ডাল', unit: ProductUnit.piece,
        salePricePaisa: 1000, costPricePaisa: 800, stockMilli: 2500);
    const c = Product(
        id: 'c', name: 'তেল', unit: ProductUnit.piece,
        salePricePaisa: 5000, costPricePaisa: 4000, stockMilli: -3000);
    expect(stockValuePaisa([a, b, c], byCost: true), 60000 + 2000);
    expect(stockValuePaisa([a, b, c], byCost: false), 70000 + 2500);
    expect(stockValuePaisa([], byCost: true), 0);
  });

  testWidgets('পণ্যের পাতায় মোট স্টকের দাম দেখায়', (t) async {
    final repo = FakeProductRepository();
    await repo.add(
      name: 'চাল',
      unit: ProductUnit.piece,
      salePricePaisa: 7000,
      costPricePaisa: 6000,
      openingStockMilli: 10000,
    );
    await t.pumpWidget(_app(repo));
    await t.pumpAndSettle();
    expect(find.text('৳৬০০.০০'), findsOneWidget);
    expect(find.textContaining('৳৭০০.০০'), findsOneWidget);
  });

  testWidgets('খালি অবস্থা, তারপর নিশ্চিতকরণ দিয়ে পণ্য যোগ', (t) async {
    final repo = FakeProductRepository();
    await t.pumpWidget(_app(repo));
    await t.pumpAndSettle();
    expect(find.textContaining('এখনো কোনো পণ্য নেই'), findsOneWidget);

    await t.tap(find.text('পণ্য যোগ করুন'));
    await t.pumpAndSettle();

    final f = find.byType(TextFormField);
    await t.enterText(f.at(0), 'চাল');
    await t.enterText(f.at(1), '৭০');
    await t.enterText(f.at(2), '৬০');
    await t.enterText(f.at(3), '১০');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
    await t.pumpAndSettle();

    // নিশ্চিতকরণ না দেওয়া পর্যন্ত কিছু সংরক্ষিত হয় না
    expect(find.text('নিশ্চিত করুন'), findsOneWidget);
    expect(repo.productCount, 0);
    await t.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('সংরক্ষণ করুন'),
    ));
    await t.pumpAndSettle();

    expect(repo.productCount, 1);
    expect(find.text('চাল'), findsOneWidget);
    expect(find.text('১০ পিস'), findsOneWidget);
  });

  testWidgets('ভুল টাকার অঙ্কে সংরক্ষণ হয় না', (t) async {
    final repo = FakeProductRepository();
    await t.pumpWidget(_app(repo));
    await t.pumpAndSettle();
    await t.tap(find.text('পণ্য যোগ করুন'));
    await t.pumpAndSettle();
    final f = find.byType(TextFormField);
    await t.enterText(f.at(0), 'চাল');
    await t.enterText(f.at(1), '1.234');
    await t.enterText(f.at(2), '60');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
    await t.pumpAndSettle();
    expect(find.text('সঠিক টাকার অঙ্ক লিখুন'), findsOneWidget);
    expect(find.text('নিশ্চিত করুন'), findsNothing);
    expect(repo.productCount, 0);
  });

  testWidgets('স্টক সমন্বয়: কারণ ছাড়া এগোনো যায় না, তারপর স্টক বাড়ে',
      (t) async {
    final repo = FakeProductRepository();
    await repo.add(
      name: 'চাল',
      unit: ProductUnit.piece,
      salePricePaisa: 7000,
      costPricePaisa: 6000,
      openingStockMilli: 10000,
    );
    await t.pumpWidget(_app(repo));
    await t.pumpAndSettle();

    await t.tap(find.text('চাল'));
    await t.pumpAndSettle();
    await t.tap(find.text('স্টক সমন্বয়'));
    await t.pumpAndSettle();

    await t.enterText(find.byType(TextFormField), '৫');
    await t.pump();
    expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);

    await t.tap(find.text('গণনায় পার্থক্য'));
    await t.pump();
    expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);

    await t.tap(find.widgetWithText(FilledButton, 'এগিয়ে যান'));
    await t.pumpAndSettle();
    expect(find.textContaining('নতুন স্টক: ১৫ পিস'), findsOneWidget);
    await t.tap(find.text('নিশ্চিত'));
    await t.pumpAndSettle();

    expect(find.text('১৫ পিস'), findsOneWidget);
    expect(find.textContaining('স্টক সমন্বয় · গণনায় পার্থক্য'), findsOneWidget);
  });
}
