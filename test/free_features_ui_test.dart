import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/calculator/presentation/calculator_screen.dart';
import 'package:business_app/features/dashboard/presentation/reports_page.dart';
import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/plan/application/plan_providers.dart';
import 'package:business_app/features/plan/domain/plan.dart';
import 'package:business_app/features/plan/presentation/plan_screen.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/reminders/application/reminder_providers.dart';
import 'package:business_app/features/reminders/presentation/reminders_screen.dart';
import 'package:business_app/features/reports/application/reports_providers.dart';
import 'package:business_app/features/reports/domain/report.dart';
import 'package:business_app/features/reports/domain/reports_repository.dart';
import 'package:business_app/features/reports/presentation/product_ranking_screen.dart';
import 'package:business_app/features/cash/application/cash_providers.dart';
import 'package:business_app/features/purchases/application/purchases_providers.dart';
import 'package:business_app/features/sales/application/sales_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_party_repository.dart';
import 'fakes/fake_sales_cash.dart';

const _biz = Business(
    id: 'b1', ownerName: 'আলী', name: 'আলীর দোকান', type: BusinessType.grocery);

class FakeReportsRepository implements ReportsRepository {
  FakeReportsRepository({this.stats = const []});
  final List<ProductStat> stats;

  @override
  Stream<List<DayReport>> watchDays(
      {required DateTime from, required DateTime to}) {
    final out = <DayReport>[];
    for (var d = DateTime(from.year, from.month, from.day);
        !d.isAfter(to);
        d = DateTime(d.year, d.month, d.day + 1)) {
      final today = d == DateTime(to.year, to.month, to.day);
      out.add(DayReport(
        day: d,
        salesPaisa: today ? 500000 : 0,
        salesCount: today ? 2 : 0,
        grossProfitPaisa: today ? 100000 : 0,
        expensesPaisa: today ? 20000 : 0,
      ));
    }
    return Stream.value(out);
  }

  @override
  Stream<List<ProductStat>> watchProductStats({required DateTime since}) =>
      Stream.value(stats);
}

class FakePlanRepository implements PlanRepository {
  Plan plan = const Plan();
  @override
  Future<Plan> load() async => plan;
  @override
  Future<void> save(Plan p) async => plan = p;
}

Widget _wrap(Widget child, List<Override> overrides) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: child),
    );

void main() {
  testWidgets('ক্যালকুলেটর: বোতাম চেপে বাংলা অঙ্কে ফল দেখায়', (t) async {
    await t.pumpWidget(_wrap(const CalculatorScreen(), []));
    for (final k in ['১', '২', '+', '৩']) {
      await t.tap(find.widgetWithText(FilledButton, k));
      await t.pump();
    }
    expect(find.byKey(const Key('calc_input')), findsOneWidget);
    expect(tester(t, 'calc_input'), '১২+৩');
    expect(tester(t, 'calc_result'), '= ১৫');
    await t.tap(find.widgetWithText(FilledButton, '='));
    await t.pump();
    expect(tester(t, 'calc_input'), '১৫');
  });

  testWidgets('রিপোর্ট: আজের মোট বিক্রি ও লাভ (খরচ বাদে)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const ReportsPage(), [
      reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
      salesRepositoryProvider.overrideWithValue(FakeSalesRepository()),
      purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
      cashRepositoryProvider.overrideWithValue(FakeCashRepository()),
    ]));
    await t.pumpAndSettle();
    expect(find.text('৳৫,০০০.০০'), findsOneWidget); // বিক্রি
    expect(find.text('৳৮০০.০০'), findsOneWidget); // লাভ = ১০০০ − ২০০
    await t.tap(find.text('৭ দিন'));
    await t.pumpAndSettle();
    expect(find.text('দিনভিত্তিক বিক্রি'), findsOneWidget);
  });

  testWidgets('জনপ্রিয় পণ্য তালিকা সঠিক ক্রমে', (t) async {
    await t.pumpWidget(_wrap(const ProductRankingScreen(popular: true), [
      reportsRepositoryProvider.overrideWithValue(FakeReportsRepository(stats: [
        const ProductStat(productId: 'a', name: 'চাল', unit: ProductUnit.kg, soldQtyMilli: 2000, soldPaisa: 24000, stockMilli: 1000),
        const ProductStat(productId: 'b', name: 'ডাল', unit: ProductUnit.kg, soldQtyMilli: 5000, soldPaisa: 60000, stockMilli: 1000),
        const ProductStat(productId: 'c', name: 'তেল', unit: ProductUnit.litre, soldQtyMilli: 0, soldPaisa: 0, stockMilli: 1000),
      ])),
    ]));
    await t.pumpAndSettle();
    expect(find.text('তেল'), findsNothing);
    final dal = t.getTopLeft(find.text('ডাল')).dy;
    final chal = t.getTopLeft(find.text('চাল')).dy;
    expect(dal < chal, isTrue);
  });

  group('তাগাদা', () {
    late FakePartyRepository parties;
    final opened = <Uri>[];

    Future<void> setup(WidgetTester t, {bool openOk = true}) async {
      opened.clear();
      parties = FakePartyRepository();
      await parties.add(
          kind: PartyKind.customer,
          name: 'রহিম',
          phone: '01712345678',
          openingBalancePaisa: 150000);
      await parties.add(
          kind: PartyKind.customer, name: 'করিম', openingBalancePaisa: 0);
      await parties.add(
          kind: PartyKind.customer,
          name: 'সালাম',
          openingBalancePaisa: 70000); // ফোন নেই
      await t.pumpWidget(_wrap(const RemindersScreen(), [
        partyRepositoryProvider.overrideWithValue(parties),
        myBusinessProvider.overrideWith((ref) async => _biz),
        urlOpenerProvider.overrideWithValue((u) async {
          opened.add(u);
          return openOk;
        }),
      ]));
      await t.pumpAndSettle();
    }

    testWidgets('শুধু যাদের বাকি আছে তারা, বেশি বাকি আগে', (t) async {
      await setup(t);
      expect(find.text('করিম'), findsNothing);
      expect(t.getTopLeft(find.text('রহিম')).dy <
          t.getTopLeft(find.text('সালাম')).dy, isTrue);
      expect(find.text('ফোন নম্বর নেই'), findsOneWidget);
    });

    testWidgets('SMS বোতামে সঠিক লিংক খোলে', (t) async {
      await setup(t);
      await t.tap(find.text('রহিম'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'SMS'));
      await t.pumpAndSettle();
      expect(opened, hasLength(1));
      expect(opened.single.scheme, 'sms');
      expect(opened.single.toString(), contains('8801712345678'));
      expect(Uri.decodeComponent(opened.single.toString()), contains('আলীর দোকান'));
    });

    testWidgets('ফোন নম্বর না থাকলে SMS/WhatsApp বন্ধ', (t) async {
      await setup(t);
      await t.tap(find.text('সালাম'));
      await t.pumpAndSettle();
      final sms = t.widget<FilledButton>(find.widgetWithText(FilledButton, 'SMS'));
      expect(sms.onPressed, isNull);
      expect(find.textContaining('শুধু কপি করা যাবে'), findsOneWidget);
    });

    testWidgets('অ্যাপ খুলতে না পারলে ভুয়া সফলতা নয়, ত্রুটি দেখায়', (t) async {
      await setup(t, openOk: false);
      await t.tap(find.text('রহিম'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'WhatsApp'));
      await t.pumpAndSettle();
      expect(find.textContaining('অ্যাপ খোলা যায়নি'), findsOneWidget);
    });
  });

  testWidgets('পরিকল্পনা: লক্ষ্য ঠিক করলে অগ্রগতি দেখায়', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    final plan = FakePlanRepository();
    await t.pumpWidget(_wrap(const PlanScreen(), [
      planRepositoryProvider.overrideWithValue(plan),
      reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
    ]));
    await t.pumpAndSettle();
    expect(find.text('লক্ষ্য ঠিক করা নেই'), findsNWidgets(2));
    await t.tap(find.text('লক্ষ্য ঠিক করুন'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'বিক্রির লক্ষ্য'), '10000');
    await t.pump();
    await t.tap(find.text('সংরক্ষণ'));
    await t.pumpAndSettle();
    expect(plan.plan.salesTargetPaisa, 1000000);
    expect(plan.plan.profitTargetPaisa, isNull);
    expect(find.textContaining('৳১০,০০০.০০'), findsWidgets);
    expect(find.text('লক্ষ্য ঠিক করা নেই'), findsOneWidget); // লাভের লক্ষ্য বাকি
  });

  testWidgets('পরিকল্পনা: ভুল অঙ্ক সংরক্ষণ হয় না', (t) async {
    final plan = FakePlanRepository();
    await t.pumpWidget(_wrap(const PlanScreen(), [
      planRepositoryProvider.overrideWithValue(plan),
      reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
    ]));
    await t.pumpAndSettle();
    await t.tap(find.text('লক্ষ্য ঠিক করুন'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'বিক্রির লক্ষ্য'), 'abc');
    await t.pump();
    await t.tap(find.text('সংরক্ষণ'));
    await t.pumpAndSettle();
    expect(find.textContaining('সঠিক অঙ্ক'), findsOneWidget);
    expect(plan.plan.salesTargetPaisa, isNull);
  });
}

String tester(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(Key(key))).data!;
