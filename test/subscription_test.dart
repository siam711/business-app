import 'package:business_app/features/admin/application/admin_providers.dart';
import 'package:business_app/features/admin/domain/admin_subscription.dart';
import 'package:business_app/features/admin/presentation/admin_subscription_tab.dart';
import 'package:business_app/features/subscription/application/gold_gate.dart';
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
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(f),
        paymentPollIntervalProvider.overrideWithValue(const Duration(milliseconds: 100)),
      ],
      child: const MaterialApp(home: SubscriptionScreen()),
    ));
    await t.pumpAndSettle();
    return f;
  }

  group('গ্রাহক স্ক্রিন', () {
    Future<void> openPay(WidgetTester t, {String plan = 'p3', String method = 'method_nagad'}) async {
      await t.tap(find.byKey(Key('plan_$plan')));
      await t.pump();
      await t.tap(find.byKey(const Key('nextBtn')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key(method)));
      await t.pump();
      await t.tap(find.byKey(const Key('methodNext')));
      await t.pumpAndSettle();
    }

    Future<void> fill(WidgetTester t, String sender, String trx) async {
      await t.enterText(find.widgetWithText(TextField, 'যে নম্বর থেকে টাকা পাঠিয়েছেন'), sender);
      await t.enterText(find.widgetWithText(TextField, 'ট্রানজ্যাকশন আইডি (TrxID)'), trx);
      await t.pump();
    }

    testWidgets('ফ্রি অবস্থা, প্যাকেজ কার্ড ও সুবিধা দেখায়', (t) async {
      await pumpUser(t);
      expect(find.text('আপনি ফ্রি ভার্সনে আছেন'), findsOneWidget);
      expect(find.text('৳৬০.০০'), findsWidgets);
      expect(find.text('৳১৭০.০০'), findsWidgets);
      expect(find.text('রেগুলার'), findsOneWidget);
      expect(find.text('বেস্ট ডিল'), findsOneWidget);
      expect(find.textContaining('ক্লাউড ব্যাকআপ'), findsWidgets);
      expect(find.byKey(const Key('nextBtn')), findsOneWidget);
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

    testWidgets('মেসেজের সংখ্যা: ১ মাস ২৫, ৩ মাস ৭৫, ১ বছর ৩৫০', (t) async {
      expect(messageQuota(1), 25);
      expect(messageQuota(3), 75);
      expect(messageQuota(12), 350);
      expect(messageQuota(6), isNull);
    });

    testWidgets('পরবর্তী চাপলে নিচ থেকে বিকাশ/নগদ বেছে নেওয়ার পপআপ ওঠে; না বাছলে এগোনো যায় না', (t) async {
      await pumpUser(t);
      await t.tap(find.byKey(const Key('nextBtn')));
      await t.pumpAndSettle();
      expect(find.text('পেমেন্টের মাধ্যম সিলেক্ট করি'), findsOneWidget);
      expect(find.byKey(const Key('method_bkash')), findsOneWidget);
      expect(find.byKey(const Key('method_nagad')), findsOneWidget);
      // মাধ্যম না বেছে পরবর্তী চাপলে কিছু হয় না
      await t.tap(find.byKey(const Key('methodNext')));
      await t.pumpAndSettle();
      expect(find.text('যে নম্বর থেকে টাকা পাঠিয়েছেন'), findsNothing);
    });

    testWidgets('মাধ্যম বাছলে কীভাবে পেমেন্ট করবেন ও নম্বর দেখায়', (t) async {
      await pumpUser(t);
      await openPay(t, method: 'method_bkash');
      expect(find.textContaining('কীভাবে পেমেন্ট করবেন'), findsOneWidget);
      expect(find.textContaining('০১৭১১১১১১১১'), findsWidgets);
      expect(find.byKey(const Key('copyNumber')), findsOneWidget);
      expect(find.byKey(const Key('confirmPay')), findsOneWidget);
    });

    testWidgets('ভুল নম্বর বা TrxID দিলে জমা হয় না', (t) async {
      final f = await pumpUser(t);
      await openPay(t);
      await fill(t, '12345', 'ab');
      await t.tap(find.byKey(const Key('confirmPay')));
      await t.pumpAndSettle();
      expect(find.textContaining('১১ অঙ্কের সেই নম্বর'), findsOneWidget);
      expect(find.textContaining('৬-২০ অক্ষরের'), findsOneWidget);
      expect(f.submitted, isEmpty);
    });

    testWidgets('সঠিক তথ্য: জমা হয় (বাংলা অঙ্ক ও ছোট হাতের TrxID ঠিক), তারপর "অপেক্ষা করুন" পপআপ', (t) async {
      final f = await pumpUser(t);
      await openPay(t);
      await fill(t, '০১৮১২৩৪৫৬৭৮', 'abc 12345');
      await t.tap(find.byKey(const Key('confirmPay')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(f.submitted.single, ('p3', PayMethod.nagad, '01812345678', 'ABC12345'));
      expect(find.byKey(const Key('waitTitle')), findsOneWidget);
      expect(find.text('দয়া করে অপেক্ষা করুন'), findsOneWidget);
      expect(find.text('আপনার পেমেন্ট যাচাই হচ্ছে।'), findsOneWidget);
      await t.tap(find.byKey(const Key('waitClose')));
      await t.pumpAndSettle();
    });

    testWidgets('মালিক অনুমোদন করলে পপআপ নিজে থেকেই "যাচাই হয়েছে" হয়ে যায়', (t) async {
      final f = await pumpUser(t);
      await openPay(t);
      await fill(t, '01812345678', 'ABC12345');
      await t.tap(find.byKey(const Key('confirmPay')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('দয়া করে অপেক্ষা করুন'), findsOneWidget);
      f.requests = [
        PaymentRequest(id: '1', planName: '৩ মাস', months: 3, amountPaisa: 17000, method: PayMethod.nagad,
            trxId: 'ABC12345', status: PaymentStatus.approved, rejectReason: null, createdAt: DateTime(2026, 12, 9)),
      ];
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('পেমেন্ট যাচাই হয়েছে'), findsOneWidget);
      await t.tap(find.byKey(const Key('waitClose')));
      await t.pumpAndSettle();
    });

    testWidgets('মালিক বাতিল করলে কারণসহ দেখায়', (t) async {
      final f = await pumpUser(t);
      await openPay(t);
      await fill(t, '01812345678', 'ABC12345');
      await t.tap(find.byKey(const Key('confirmPay')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      f.requests = [
        PaymentRequest(id: '1', planName: '৩ মাস', months: 3, amountPaisa: 17000, method: PayMethod.nagad,
            trxId: 'ABC12345', status: PaymentStatus.rejected, rejectReason: 'টাকা আসেনি', createdAt: DateTime(2026, 12, 9)),
      ];
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('পেমেন্ট যাচাই করা যায়নি'), findsOneWidget);
      expect(find.textContaining('কারণ: টাকা আসেনি'), findsOneWidget);
      await t.tap(find.byKey(const Key('waitClose')));
      await t.pumpAndSettle();
    });

    testWidgets('জমা দিতে গিয়ে ত্রুটি হলে পপআপেই বার্তা, অপেক্ষার পপআপ আসে না', (t) async {
      final f = FakeSub()..failWith = const PostgrestException(message: 'dup', code: '23505');
      await pumpUser(t, fake: f);
      await openPay(t);
      await fill(t, '01812345678', 'ABC12345');
      await t.tap(find.byKey(const Key('confirmPay')));
      await t.pumpAndSettle();
      expect(find.textContaining('আগেই ব্যবহার'), findsOneWidget);
      expect(find.byKey(const Key('waitTitle')), findsNothing);
    });

    testWidgets('ত্রুটির বার্তাগুলো বাংলায় স্পষ্ট', (t) async {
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

    testWidgets('একটি মাধ্যমের নম্বর না থাকলে সেটি বন্ধ থাকে', (t) async {
      final f = FakeSub()
        ..st = const SubscriptionStatus(expiresAt: null, active: false, enforced: true,
            bkashNumber: '01711111111', nagadNumber: '', note: '');
      await pumpUser(t, fake: f);
      await t.tap(find.byKey(const Key('nextBtn')));
      await t.pumpAndSettle();
      expect(find.text('এখন চালু নেই'), findsOneWidget);
      await t.tap(find.byKey(const Key('method_nagad')));
      await t.pump();
      await t.tap(find.byKey(const Key('methodNext')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('confirmPay')), findsNothing);
    });
  });



  group('গোল্ড লক', () {
    Future<List<bool>> pumpGate(WidgetTester t, SubscriptionStatus st, {bool failStatus = false}) async {
      t.view.physicalSize = const Size(1080, 3200);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final f = FakeSub()..st = st;
      final results = <bool>[];
      await t.pumpWidget(ProviderScope(
        overrides: [
          if (!failStatus) subscriptionRepositoryProvider.overrideWithValue(f),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (ctx, ref, _) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const Key('try'),
                  onPressed: () async =>
                      results.add(await goldOpen(ctx, ref, GoldFeature.ranking)),
                  child: const Text('চেষ্টা'),
                ),
              ),
            ),
          ),
        ),
      ));
      await t.tap(find.byKey(const Key('try')));
      await t.pumpAndSettle();
      return results;
    }

    const free = SubscriptionStatus(
        expiresAt: null, active: false, enforced: true,
        bkashNumber: '01711111111', nagadNumber: '', note: '');

    testWidgets('ফ্রি ও পেওয়াল চালু: গোল্ড পেজে নিয়ে যায়, বার্তায় ফিচারের নাম থাকে', (t) async {
      final r = await pumpGate(t, free);
      expect(find.byType(SubscriptionScreen), findsOneWidget);
      expect(find.byKey(const Key('lockBanner')), findsOneWidget);
      expect(find.textContaining('"জনপ্রিয় ও কম বিক্রির পণ্য" গোল্ডের সুবিধা'), findsOneWidget);
      expect(r, isEmpty); // এখনো ফেরেনি
      await t.pageBack();
      await t.pumpAndSettle();
      expect(r, [false]);
    });

    testWidgets('পেওয়াল বন্ধ থাকলে সরাসরি খোলে', (t) async {
      final r = await pumpGate(
          t,
          const SubscriptionStatus(expiresAt: null, active: false, enforced: false,
              bkashNumber: '', nagadNumber: '', note: ''));
      expect(find.byType(SubscriptionScreen), findsNothing);
      expect(r, [true]);
    });

    testWidgets('গোল্ড চালু থাকলে খোলে', (t) async {
      final r = await pumpGate(
          t,
          SubscriptionStatus(expiresAt: DateTime(2099), active: true, enforced: true,
              bkashNumber: '', nagadNumber: '', note: ''));
      expect(r, [true]);
    });

    testWidgets('অবস্থা জানা না গেলে (অফলাইন) দোকানির কাজ আটকায় না', (t) async {
      final r = await pumpGate(t, free, failStatus: true);
      expect(find.byType(SubscriptionScreen), findsNothing);
      expect(r, [true]);
    });

    testWidgets('গোল্ড পেজে সুবিধার তালিকা ও পার্থক্যের টেবিল আছে', (t) async {
      await pumpUser(t);
      expect(find.text('জনপ্রিয় পণ্য'), findsOneWidget);
      expect(find.text('কম বিক্রি পণ্য'), findsOneWidget);
      expect(find.text('ব্যবসার পরিকল্পনা'), findsOneWidget);
      expect(find.text('আনলিমিটেড কাস্টমার'), findsOneWidget);
      expect(find.text('২৫টি লেনদেন মেসেজ'), findsOneWidget); // ১ মাস (ডিফল্ট)
      await t.tap(find.byKey(const Key('plan_p3')));
      await t.pump();
      expect(find.text('৭৫টি লেনদেন মেসেজ'), findsOneWidget);
      await t.tap(find.byKey(const Key('infoBtn')));
      await t.pumpAndSettle();
      expect(find.text('ফ্রি ও গোল্ডের পার্থক্য'), findsOneWidget);
      expect(find.text('৩০ জন'), findsOneWidget);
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

    testWidgets('অপেক্ষায়/অনুমোদিত/বাতিলের সারাংশ দেখায়', (t) async {
      await pumpAdmin(t);
      expect(find.text('অপেক্ষায় ১ · অনুমোদিত ০ · বাতিল ১'), findsOneWidget);
    });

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

