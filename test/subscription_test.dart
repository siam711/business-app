import 'package:business_app/features/admin/application/admin_providers.dart';
import 'package:business_app/features/admin/domain/admin_subscription.dart';
import 'package:business_app/features/admin/presentation/admin_subscription_tab.dart';
import 'package:business_app/features/subscription/application/subscription_providers.dart';
import 'package:business_app/features/subscription/domain/subscription.dart';
import 'package:business_app/features/subscription/presentation/subscription_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class FakeSub implements SubscriptionRepository {
  SubscriptionStatus st = const SubscriptionStatus(
      expiresAt: null, active: false, enforced: true,
      bkashNumber: '01711111111', nagadNumber: '01822222222', note: '');
  final submitted = <(String, PayMethod, String, String)>[];
  Object? failWith;
  var requests = <PaymentRequest>[];
  @override
  Future<SubscriptionStatus> status() async => st;
  @override
  Future<List<SubscriptionPlan>> plans() async => const [
        SubscriptionPlan(id: 'p1', name: '১ মাস', months: 1, pricePaisa: 6000),
        SubscriptionPlan(id: 'p3', name: '৩ মাস', months: 3, pricePaisa: 17000),
      ];
  @override
  Future<List<PaymentRequest>> myRequests() async => requests;
  @override
  Future<void> submit({required String planId, required PayMethod method, required String senderNumber, required String trxId}) async {
    if (failWith != null) throw failWith!;
    submitted.add((planId, method, senderNumber, trxId));
  }
}

class FakeAdminSub implements AdminSubscriptionRepository {
  final decisions = <(String, bool, String?)>[];
  final savedPlans = <(String?, String, int, int, bool)>[];
  final settingsSet = <String, String>{};
  Map<String, String> current = {'bkash_number': '', 'nagad_number': '', 'payment_note': '', 'paywall_enforced': 'false'};
  var list = [
    AdminPayment(id: 'r1', fullName: 'রহিম', phone: '01712345678', email: 'r@x.com', planName: '৩ মাস', months: 3,
        amountPaisa: 17000, method: 'bkash', senderNumber: '01712345678', trxId: 'ABC12345', status: 'pending',
        rejectReason: null, createdAt: DateTime(2026, 12, 9, 10)),
    AdminPayment(id: 'r2', fullName: 'করিম', phone: null, email: 'k@x.com', planName: '১ মাস', months: 1,
        amountPaisa: 6000, method: 'nagad', senderNumber: '01812345678', trxId: 'NAG99999', status: 'rejected',
        rejectReason: 'টাকা আসেনি', createdAt: DateTime(2026, 12, 8, 10)),
  ];
  @override
  Future<List<AdminPayment>> payments() async => list;
  @override
  Future<void> decide(String id, {required bool approve, String? reason}) async => decisions.add((id, approve, reason));
  @override
  Future<List<AdminPlan>> plans() async => const [AdminPlan(id: 'p1', name: '১ মাস', months: 1, pricePaisa: 6000, active: true, sortOrder: 1)];
  @override
  Future<void> savePlan({String? id, required String name, required int months, required int pricePaisa, required bool active, required int sortOrder}) async =>
      savedPlans.add((id, name, months, pricePaisa, active));
  @override
  Future<Map<String, String>> settings() async => current;
  @override
  Future<void> setSetting(String key, String value) async => settingsSet[key] = value;
  @override
  Future<void> grant(String userId, int months) async {}
}

void main() {
  Future<FakeSub> pumpUser(WidgetTester t, {FakeSub? fake}) async {
    t.view.physicalSize = const Size(1080, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final f = fake ?? FakeSub();
    await t.pumpWidget(ProviderScope(
      overrides: [subscriptionRepositoryProvider.overrideWithValue(f)],
      child: const MaterialApp(home: SubscriptionScreen()),
    ));
    await t.pumpAndSettle();
    return f;
  }

  group('গ্রাহক স্ক্রিন', () {
    testWidgets('ফ্রি অবস্থা, প্ল্যান ও পেমেন্ট নম্বর দেখায়', (t) async {
      await pumpUser(t);
      expect(find.text('আপনি ফ্রি ভার্সনে আছেন'), findsOneWidget);
      expect(find.text('৳৬০.০০'), findsOneWidget);
      expect(find.text('৳১৭০.০০'), findsOneWidget);
      expect(find.textContaining('০১৭১১১১১১১১'), findsOneWidget);
      expect(find.textContaining('পরে ক্লাউড ব্যাকআপ'), findsNothing); // পেওয়াল চালু অবস্থার লেখা
      expect(find.textContaining('ক্লাউড ব্যাকআপ নেওয়া'), findsOneWidget);
    });

    testWidgets('পেওয়াল বন্ধ থাকলে "এখন সব খোলা" বার্তা', (t) async {
      final f = FakeSub()
        ..st = const SubscriptionStatus(expiresAt: null, active: false, enforced: false,
            bkashNumber: '01711111111', nagadNumber: '', note: '');
      await pumpUser(t, fake: f);
      expect(find.textContaining('এখন সব সুবিধা সবার জন্য খোলা'), findsOneWidget);
    });

    testWidgets('চালু সাবস্ক্রিপশনে মেয়াদ দেখায়', (t) async {
      final f = FakeSub()
        ..st = SubscriptionStatus(expiresAt: DateTime(2027, 1, 5, 12), active: true, enforced: true,
            bkashNumber: '01711111111', nagadNumber: '', note: '');
      await pumpUser(t, fake: f);
      expect(find.text('সাবস্ক্রিপশন চালু আছে'), findsOneWidget);
      expect(find.textContaining('মেয়াদ শেষ:'), findsOneWidget);
    });

    testWidgets('প্ল্যান না বেছে বা ভুল তথ্যে জমা হয় না', (t) async {
      final f = await pumpUser(t);
      await t.tap(find.text('অনুরোধ পাঠান'));
      await t.pumpAndSettle();
      expect(find.text('আগে একটি প্ল্যান বাছুন।'), findsOneWidget);
      await t.tap(find.text('৩ মাস'));
      await t.enterText(find.widgetWithText(TextField, 'যে নম্বর থেকে টাকা পাঠিয়েছেন'), '12345');
      await t.enterText(find.widgetWithText(TextField, 'ট্রানজ্যাকশন আইডি (TrxID)'), 'ab');
      await t.pump();
      await t.tap(find.text('অনুরোধ পাঠান'));
      await t.pumpAndSettle();
      expect(find.textContaining('১১ অঙ্কের সেই নম্বর'), findsOneWidget);
      expect(find.textContaining('৬-২০ অক্ষরের'), findsOneWidget);
      expect(f.submitted, isEmpty);
    });

    testWidgets('সঠিক তথ্য: নিশ্চিত করে জমা; বাংলা অঙ্ক ও ছোট হাতের TrxID ঠিক হয়', (t) async {
      final f = await pumpUser(t);
      await t.tap(find.text('৩ মাস'));
      await t.tap(find.text('নগদ'));
      await t.enterText(find.widgetWithText(TextField, 'যে নম্বর থেকে টাকা পাঠিয়েছেন'), '০১৮১২৩৪৫৬৭৮');
      await t.enterText(find.widgetWithText(TextField, 'ট্রানজ্যাকশন আইডি (TrxID)'), 'abc 12345');
      await t.pump();
      await t.tap(find.text('অনুরোধ পাঠান'));
      await t.pumpAndSettle();
      expect(find.text('অনুরোধ পাঠাবেন?'), findsOneWidget);
      await t.tap(find.text('না'));
      await t.pumpAndSettle();
      expect(f.submitted, isEmpty);
      await t.tap(find.text('অনুরোধ পাঠান'));
      await t.pumpAndSettle();
      await t.tap(find.text('হ্যাঁ, পাঠান'));
      await t.pumpAndSettle();
      expect(f.submitted.single, ('p3', PayMethod.nagad, '01812345678', 'ABC12345'));
      expect(find.textContaining('অনুরোধ জমা হয়েছে'), findsOneWidget);
    });

    testWidgets('একই TrxID আগে ব্যবহার হলে স্পষ্ট বার্তা', (t) async {
      expect(paymentErrorText(const PostgrestException(message: 'dup', code: '23505')),
          contains('আগেই ব্যবহার'));
      expect(paymentErrorText(const PostgrestException(message: 'x', code: '54000')),
          contains('৩টি অনুরোধ'));
    });

    testWidgets('আমার অনুরোধের অবস্থা: অপেক্ষা/চালু/বাতিল-কারণ', (t) async {
      final f = FakeSub()
        ..requests = [
          PaymentRequest(id: '1', planName: '১ মাস', months: 1, amountPaisa: 6000, method: PayMethod.bkash,
              trxId: 'AAA11111', status: PaymentStatus.pending, rejectReason: null, createdAt: DateTime(2026, 12, 9)),
          PaymentRequest(id: '2', planName: '৩ মাস', months: 3, amountPaisa: 17000, method: PayMethod.nagad,
              trxId: 'BBB22222', status: PaymentStatus.approved, rejectReason: null, createdAt: DateTime(2026, 12, 8)),
          PaymentRequest(id: '3', planName: '১ মাস', months: 1, amountPaisa: 6000, method: PayMethod.bkash,
              trxId: 'CCC33333', status: PaymentStatus.rejected, rejectReason: 'টাকা আসেনি', createdAt: DateTime(2026, 12, 7)),
        ];
      await pumpUser(t, fake: f);
      await t.scrollUntilVisible(find.textContaining('টাকা আসেনি'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('যাচাইয়ের অপেক্ষায়'), findsOneWidget);
      expect(find.textContaining('চালু হয়েছে'), findsOneWidget);
      expect(find.textContaining('বাতিল: টাকা আসেনি'), findsOneWidget);
    });

    testWidgets('পেমেন্ট নম্বর না থাকলে জমা বন্ধ', (t) async {
      final f = FakeSub()
        ..st = const SubscriptionStatus(expiresAt: null, active: false, enforced: true,
            bkashNumber: '', nagadNumber: '', note: '');
      await pumpUser(t, fake: f);
      final btn = t.widget<FilledButton>(find.widgetWithText(FilledButton, 'অনুরোধ পাঠান'));
      expect(btn.onPressed, isNull);
    });
  });

  group('অ্যাডমিন ট্যাব', () {
    Future<FakeAdminSub> pumpAdmin(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 3200);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final f = FakeAdminSub();
      await t.pumpWidget(ProviderScope(
        overrides: [adminSubscriptionRepositoryProvider.overrideWithValue(f)],
        child: const MaterialApp(home: Scaffold(body: AdminSubscriptionTab())),
      ));
      await t.pumpAndSettle();
      return f;
    }

    testWidgets('অনুমোদন: নিশ্চিতকরণ চায়, হ্যাঁ বললে পাঠায়', (t) async {
      final f = await pumpAdmin(t);
      expect(find.textContaining('ABC12345'), findsOneWidget);
      await t.tap(find.text('অনুমোদন'));
      await t.pumpAndSettle();
      expect(find.textContaining('টাকা এসেছে কি না'), findsOneWidget);
      await t.tap(find.text('না'));
      await t.pumpAndSettle();
      expect(f.decisions, isEmpty);
      await t.tap(find.text('অনুমোদন'));
      await t.pumpAndSettle();
      await t.tap(find.text('হ্যাঁ, চালু করুন'));
      await t.pumpAndSettle();
      expect(f.decisions.single, ('r1', true, null));
    });

    testWidgets('বাতিল: কারণসহ', (t) async {
      final f = await pumpAdmin(t);
      await t.tap(find.widgetWithText(OutlinedButton, 'বাতিল'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'টাকা পাইনি');
      await t.tap(find.text('বাতিল করুন'));
      await t.pumpAndSettle();
      expect(f.decisions.single, ('r1', false, 'টাকা পাইনি'));
      expect(find.textContaining('বাতিল: টাকা আসেনি'), findsOneWidget);
    });

    testWidgets('প্ল্যানের দাম বদলানো (টাকা → পয়সা)', (t) async {
      final f = await pumpAdmin(t);
      await t.scrollUntilVisible(find.widgetWithText(ListTile, '১ মাস · ৳৬০.০০'), 300, scrollable: find.byType(Scrollable).first);
      await t.tap(find.widgetWithText(ListTile, '১ মাস · ৳৬০.০০'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, 'দাম (টাকা)'), '৫৫');
      await t.tap(find.text('সংরক্ষণ'));
      await t.pumpAndSettle();
      expect(f.savedPlans.single, ('p1', '১ মাস', 1, 5500, true));
    });

    testWidgets('পেওয়াল চালু করতে সতর্কতা ও নিশ্চিতকরণ', (t) async {
      final f = await pumpAdmin(t);
      await t.scrollUntilVisible(find.text('পেওয়াল চালু'), 300, scrollable: find.byType(Scrollable).first);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      expect(find.text('পেওয়াল চালু করবেন?'), findsOneWidget);
      await t.tap(find.text('না'));
      await t.pumpAndSettle();
      expect(f.settingsSet, isEmpty);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      await t.tap(find.text('হ্যাঁ, চালু করুন'));
      await t.pumpAndSettle();
      expect(f.settingsSet['paywall_enforced'], 'true');
    });
  });
}

