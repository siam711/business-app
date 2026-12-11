import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/parties/presentation/parties_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_party_repository.dart';

Widget _app(FakePartyRepository repo) => ProviderScope(
      overrides: [partyRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: PartiesPage()),
    );

void main() {
  testWidgets('খালি তালিকা, নিশ্চিতকরণ দিয়ে যোগ, বিস্তারিতে টাকা পেলাম', (t) async {
    final repo = FakePartyRepository();
    await t.pumpWidget(_app(repo));
    await t.pumpAndSettle();
    expect(find.text('এখনো কোনো কাস্টমার নেই।'), findsOneWidget);

    await t.tap(find.text('নতুন যোগ করুন'));
    await t.pumpAndSettle();
    final f = find.byType(TextFormField);
    await t.enterText(f.at(0), 'রহিম');
    await t.enterText(f.at(3), '৫০০');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
    await t.pumpAndSettle();
    expect(find.text('নিশ্চিত করুন'), findsOneWidget);
    expect(repo.count, 0); // নিশ্চিত না করা পর্যন্ত সংরক্ষণ নয়
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('সংরক্ষণ করুন')));
    await t.pumpAndSettle();
    expect(repo.count, 1);
    expect(find.text('রহিম'), findsOneWidget);
    expect(find.text('৳৫০০.০০'), findsOneWidget);

    await t.tap(find.text('রহিম'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('getField')), '২০০');
    await t.pump();
    await t.tap(find.byKey(const Key('confirmEntry')));
    await t.pumpAndSettle();
    expect(find.text('সংরক্ষণ করবেন?'), findsOneWidget);
    await t.tap(find.text('হ্যাঁ, সংরক্ষণ করুন'));
    await t.pumpAndSettle();
    expect(find.text('৳৩০০.০০'), findsWidgets);
  });

  testWidgets('সাপ্লায়ার ট্যাবে আলাদা তালিকা', (t) async {
    final repo = FakePartyRepository();
    await repo.add(
        kind: PartyKind.supplier, name: 'করিম ট্রেডার্স', openingBalancePaisa: 100000);
    await t.pumpWidget(_app(repo));
    await t.pumpAndSettle();
    expect(find.text('করিম ট্রেডার্স'), findsNothing);
    await t.tap(find.text('সাপ্লায়ার'));
    await t.pumpAndSettle();
    expect(find.text('করিম ট্রেডার্স'), findsOneWidget);
    expect(find.text('দেনা'), findsOneWidget);
  });
}
