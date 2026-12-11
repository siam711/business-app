import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/parties/presentation/parties_page.dart';
import 'package:business_app/features/subscription/application/subscription_providers.dart';
import 'package:business_app/features/subscription/domain/subscription.dart';
import 'package:business_app/features/subscription/presentation/subscription_screen.dart';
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

  group('ফ্রি ভার্সনে ৩০ জন কাস্টমারের সীমা', () {
    Future<FakePartyRepository> pumpFull(WidgetTester t, SubscriptionStatus st, int n) async {
      final repo = FakePartyRepository();
      for (var i = 0; i < n; i++) {
        await repo.add(kind: PartyKind.customer, name: 'গ্রাহক $i', openingBalancePaisa: 0);
      }
      await t.pumpWidget(ProviderScope(
        overrides: [
          partyRepositoryProvider.overrideWithValue(repo),
          subscriptionRepositoryProvider.overrideWithValue(_StatusOnly(st)),
        ],
        child: const MaterialApp(home: PartiesPage()),
      ));
      await t.pumpAndSettle();
      await t.tap(find.text('নতুন যোগ করুন'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField).at(0), 'নতুন জন');
      await t.pump();
      await t.tap(find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
      await t.pumpAndSettle();
      return repo;
    }

    const free = SubscriptionStatus(
        expiresAt: null, active: false, enforced: true,
        bkashNumber: '', nagadNumber: '', note: '');

    testWidgets('৩০ জন থাকলে ৩১তম যোগ হয় না, গোল্ড পেজ খোলে', (t) async {
      final repo = await pumpFull(t, free, 30);
      expect(find.byType(SubscriptionScreen), findsOneWidget);
      expect(find.textContaining('অসীম কাস্টমার'), findsOneWidget);
      expect(repo.count, 30);
    });

    testWidgets('২৯ জন থাকলে ৩০তম যোগ হয়', (t) async {
      final repo = await pumpFull(t, free, 29);
      expect(find.byType(SubscriptionScreen), findsNothing);
      expect(find.text('নিশ্চিত করুন'), findsOneWidget);
      expect(repo.count, 29);
    });

    testWidgets('গোল্ড চালু থাকলে সীমা নেই', (t) async {
      final repo = await pumpFull(
          t,
          SubscriptionStatus(expiresAt: DateTime(2099), active: true, enforced: true,
              bkashNumber: '', nagadNumber: '', note: ''),
          30);
      expect(find.byType(SubscriptionScreen), findsNothing);
      expect(find.text('নিশ্চিত করুন'), findsOneWidget);
      expect(repo.count, 30);
    });

    testWidgets('পেওয়াল বন্ধ থাকলে সীমা নেই', (t) async {
      await pumpFull(
          t,
          const SubscriptionStatus(expiresAt: null, active: false, enforced: false,
              bkashNumber: '', nagadNumber: '', note: ''),
          30);
      expect(find.byType(SubscriptionScreen), findsNothing);
      expect(find.text('নিশ্চিত করুন'), findsOneWidget);
    });
  });
}

class _StatusOnly implements SubscriptionRepository {
  _StatusOnly(this.st);
  final SubscriptionStatus st;
  @override
  Future<SubscriptionStatus> status() async => st;
  @override
  Future<List<SubscriptionPlan>> plans() async => const [];
  @override
  Future<List<PaymentRequest>> myRequests() async => const [];
  @override
  Future<void> submit({required String planId, required PayMethod method, required String senderNumber, required String trxId}) async {}
}
