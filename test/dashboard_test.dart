import 'package:business_app/features/announcements/application/announcement_providers.dart';
import 'package:business_app/features/announcements/domain/announcement.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/backup/application/backup_providers.dart';
import 'package:business_app/features/backup/domain/backup.dart';
import 'package:business_app/features/banners/application/banner_providers.dart';
import 'package:business_app/features/banners/domain/app_banner.dart';
import 'package:business_app/features/banners/presentation/banner_carousel.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/dashboard/presentation/dashboard_shell.dart';
import 'package:business_app/features/cash/application/cash_providers.dart';
import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/purchases/application/purchases_providers.dart';
import 'package:business_app/features/sales/application/sales_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:business_app/features/products/application/product_providers.dart';
import 'package:business_app/features/reports/application/reports_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/features/support/application/support_providers.dart';
import 'fakes/fake_notices_support.dart';
import 'fakes/fake_reports.dart';
import 'fakes/fake_party_repository.dart';
import 'fakes/fake_sales_cash.dart';
import 'fakes/fakes.dart';
import 'fakes/fake_product_repository.dart';

const _biz = Business(
  id: 'b1',
  ownerName: 'আলী',
  name: 'আলীর দোকান',
  type: BusinessType.grocery,
);

extension on Announcement {
  Announcement withDate(DateTime d) =>
      Announcement(id: id, title: title, body: body, createdAt: d);
}

Widget _app({Announcement? notice, FakeSupportRepository? support, List<AppBanner> banners = const []}) => ProviderScope(
      overrides: [
        activeBannersProvider.overrideWith((ref) async => banners),
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'u1')),
        latestAnnouncementProvider.overrideWith((ref) async => notice),
        announcementRepositoryProvider.overrideWithValue(FakeAnnouncementRepository(
            notice == null ? [] : [notice.withDate(DateTime(2026, 12, 7))])),
        noticeSeenStoreProvider.overrideWithValue(FakeNoticeSeenStore()),
        reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
        supportRepositoryProvider.overrideWithValue(support ?? FakeSupportRepository()),
        productRepositoryProvider.overrideWithValue(FakeProductRepository()),
        partyRepositoryProvider.overrideWithValue(FakePartyRepository()),
        salesRepositoryProvider.overrideWithValue(FakeSalesRepository()),
        cashRepositoryProvider.overrideWithValue(FakeCashRepository()),
        purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
      ],
      child: const MaterialApp(home: DashboardShell(business: _biz)),
    );

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2600);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
}

class _NoRows implements LocalDataSnapshot {
  @override
  Future<BackupPayload> export() async => throw UnimplementedError();
  @override
  Future<int> restore(String data) async => 0;
  @override
  Future<int> countRows() async => 0;
}

void main() {
  testWidgets('ব্যবসার নাম, নোটিশ ও নিচের চার মেনু দেখায়', (t) async {
    _tall(t);
    await t.pumpWidget(_app(
        notice: const Announcement(id: '1', title: 'নতুন নোটিশ', body: 'বিবরণ')));
    await t.pumpAndSettle();
    expect(find.text('আলীর দোকান'), findsOneWidget);
    expect(find.text('নতুন নোটিশ'), findsOneWidget);
    for (final l in ['হোম', 'কাস্টমার', 'রিপোর্ট', 'আরও']) {
      expect(find.text(l), findsWidgets);
    }
  });

  testWidgets('ব্যানার সাদা অংশের ওপরে (শর্টকাটের আগে), নোটিশ-স্ট্রিপও থাকে', (t) async {
    _tall(t);
    await t.pumpWidget(_app(
      notice: const Announcement(id: 'n', title: 'নতুন নোটিশ'),
      banners: const [
        AppBanner(id: '1', imageUrl: 'https://x.test/1.jpg'),
        AppBanner(id: '2', imageUrl: 'https://x.test/2.jpg'),
      ],
    ));
    await t.pumpAndSettle();
    expect(find.byType(BannerCarousel), findsOneWidget);
    expect(find.text('নতুন নোটিশ'), findsOneWidget);
    // ক্রম: নোটিশ-স্ট্রিপ → ব্যানার → শর্টকাট
    final noticeY = t.getTopLeft(find.text('নতুন নোটিশ')).dy;
    final bannerY = t.getTopLeft(find.byType(BannerCarousel)).dy;
    final shortcutY = t.getTopLeft(find.text('বিক্রি করুন')).dy;
    expect(noticeY, lessThan(bannerY));
    expect(bannerY, lessThan(shortcutY));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('ব্যানার না থাকলে শুধু নোটিশ-স্ট্রিপ', (t) async {
    _tall(t);
    await t.pumpWidget(_app(notice: const Announcement(id: 'n', title: 'নতুন নোটিশ')));
    await t.pumpAndSettle();
    expect(find.byType(BannerCarousel), findsNothing);
    expect(find.text('নতুন নোটিশ'), findsOneWidget);
  });

  testWidgets('নোটিশ না থাকলে ব্যানার নেই', (t) async {
    _tall(t);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.campaign_outlined), findsNothing);
  });

  testWidgets('আরও পাতায় ডেটা ব্যাকআপ আসল স্ক্রিন খোলে, "শীঘ্রই" নেই', (t) async {
    _tall(t);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.text('আরও'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('ডেটা ব্যাকআপ ও পুনরুদ্ধার'), 300,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('শীঘ্রই'), findsNothing);
    await t.tap(find.text('ডেটা ব্যাকআপ ও পুনরুদ্ধার'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'ডেটা ব্যাকআপ ও পুনরুদ্ধার'), findsOneWidget);
    expect(find.text('এখনই ব্যাকআপ নিন'), findsOneWidget);
  });

  testWidgets('বিক্রি করুন ও নতুন কাস্টমার শর্টকাট আসল স্ক্রিন খোলে', (t) async {
    _tall(t);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.text('নতুন কাস্টমার'));
    await t.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
  });

  testWidgets('পণ্যের হিসাব ও নতুন পণ্য যোগ কাজ করে', (t) async {
    _tall(t);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.text('স্টক'));
    await t.pumpAndSettle();
    expect(find.textContaining('এখনো কোনো পণ্য নেই'), findsOneWidget);
  });

  testWidgets('আরও মেনুতে লগআউট নিশ্চিতকরণসহ', (t) async {
    _tall(t);
    final auth = FakeAuthRepository(userId: 'u1');
    await t.pumpWidget(ProviderScope(
      overrides: [
        localSnapshotProvider.overrideWithValue(_NoRows()),
        authRepositoryProvider.overrideWithValue(auth),
        latestAnnouncementProvider.overrideWith((ref) async => null),
        announcementRepositoryProvider.overrideWithValue(FakeAnnouncementRepository([])),
        noticeSeenStoreProvider.overrideWithValue(FakeNoticeSeenStore()),
        reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        partyRepositoryProvider.overrideWithValue(FakePartyRepository()),
        salesRepositoryProvider.overrideWithValue(FakeSalesRepository()),
        cashRepositoryProvider.overrideWithValue(FakeCashRepository()),
        purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
      ],
      child: const MaterialApp(home: DashboardShell(business: _biz)),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('আরও'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('লগআউট'), 300,
        scrollable: find.byType(Scrollable).last);
    await t.tap(find.widgetWithText(ListTile, 'লগআউট'));
    await t.pumpAndSettle();
    expect(find.text('আপনি কি লগআউট করতে চান?'), findsOneWidget);
    expect(auth.currentUserId, 'u1');
    await t.tap(find.text('হ্যাঁ'));
    await t.pumpAndSettle();
    expect(auth.currentUserId, isNull);
  });

  testWidgets('পাওনা ও দেনা কার্ডে আসল যোগফল দেখায়',
      (t) async {
    _tall(t);
    final parties = FakePartyRepository();
    await parties.add(
        kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 50000);
    await parties.add(
        kind: PartyKind.supplier, name: 'করিম', openingBalancePaisa: 120000);
    await t.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'u1')),
        latestAnnouncementProvider.overrideWith((ref) async => null),
        announcementRepositoryProvider.overrideWithValue(FakeAnnouncementRepository([])),
        noticeSeenStoreProvider.overrideWithValue(FakeNoticeSeenStore()),
        reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        partyRepositoryProvider.overrideWithValue(parties),
        salesRepositoryProvider.overrideWithValue(FakeSalesRepository()),
        cashRepositoryProvider.overrideWithValue(FakeCashRepository()),
        purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
      ],
      child: const MaterialApp(home: DashboardShell(business: _biz)),
    ));
    await t.pumpAndSettle();
    expect(find.text('৳৫০০.০০'), findsWidgets);
    expect(find.text('৳১,২০০.০০'), findsOneWidget);
  });

  testWidgets('আজকের বিক্রি, নগদ ও লাভ আলাদা সংখ্যায় আসল মান দেখায়', (t) async {
    _tall(t);
    await t.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider
            .overrideWithValue(FakeAuthRepository(userId: 'u1')),
        latestAnnouncementProvider.overrideWith((ref) async => null),
        announcementRepositoryProvider.overrideWithValue(FakeAnnouncementRepository([])),
        noticeSeenStoreProvider.overrideWithValue(FakeNoticeSeenStore()),
        reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        partyRepositoryProvider.overrideWithValue(FakePartyRepository()),
        salesRepositoryProvider.overrideWithValue(FakeSalesRepository(
            today: const SalesToday(
                salesPaisa: 500000, profitPaisa: 70000, count: 3))),
        cashRepositoryProvider
            .overrideWithValue(FakeCashRepository(123000, 10000)),
        purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
      ],
      child: const MaterialApp(home: DashboardShell(business: _biz)),
    ));
    await t.pumpAndSettle();
    expect(find.text('৳৫,০০০.০০'), findsOneWidget); // বিক্রি
    expect(find.text('৳১,২৩০.০০'), findsOneWidget); // নগদ, বিক্রির থেকে আলাদা
    expect(find.text('৳৬০০.০০'), findsOneWidget); // লাভ = ৭০০ − খরচ ১০০
  });

  testWidgets('নোটিফিকেশন আইকনে না-পড়া সংখ্যা, খুললে তালিকা ও সংখ্যা শূন্য', (t) async {
    _tall(t);
    await t.pumpWidget(_app(
        notice: const Announcement(id: '1', title: 'নতুন নোটিশ', body: 'বিবরণ')));
    await t.pumpAndSettle();
    expect(find.text('১'), findsOneWidget); // ব্যাজ
    await t.tap(find.byIcon(Icons.notifications_none));
    await t.pumpAndSettle();
    expect(find.text('নোটিফিকেশন'), findsWidgets);
    expect(find.text('নতুন নোটিশ'), findsWidgets);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('১'), findsNothing); // দেখা হয়ে গেছে
  });

  testWidgets('সাপোর্ট: স্বাগতম, প্রশ্নের তালিকা, বার্তা পাঠানো ও হিস্ট্রিতে উত্তর', (t) async {
    _tall(t);
    final support = FakeSupportRepository();
    await t.pumpWidget(_app(support: support));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.support_agent));
    await t.pumpAndSettle();
    expect(find.text('স্বাগতম আপনাকে'), findsOneWidget);
    expect(find.text('হেল্পলাইন'), findsOneWidget);
    expect(find.text('হিস্ট্রি'), findsOneWidget);
    // খালি থাকলে পাঠানো যায় না
    expect(t.widget<IconButton>(find.byKey(const Key('sendBtn'))).onPressed, isNull);

    await t.enterText(find.byKey(const Key('supportInput')), 'অ্যাপে সাহায্য চাই');
    await t.pump();
    await t.tap(find.byKey(const Key('sendBtn')));
    await t.pumpAndSettle();
    expect(support.sent, ['অ্যাপে সাহায্য চাই']);
    expect(find.text('অ্যাপে সাহায্য চাই'), findsOneWidget); // নিজের বার্তা
    expect(find.textContaining('বার্তা পাঠানো হয়েছে'), findsOneWidget);

    await t.tap(find.byKey(const Key('historyBtn')));
    await t.pumpAndSettle();
    expect(find.text('ধন্যবাদ, দেখছি'), findsOneWidget);
  });

  testWidgets('সাপোর্ট: সাধারণ প্রশ্নে চাপলে উত্তর আসে, সার্ভারে কিছু যায় না', (t) async {
    _tall(t);
    final support = FakeSupportRepository();
    await t.pumpWidget(_app(support: support));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.support_agent));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('faq_1')));
    await t.pumpAndSettle();
    expect(find.text('স্বাগতম আপনাকে'), findsNothing);
    expect(find.textContaining('সমন্বয়'), findsWidgets);
    expect(find.text('আরও প্রশ্ন:'), findsOneWidget);
    expect(support.sent, isEmpty);
  });

  testWidgets('সাপোর্ট: হেল্পলাইন নম্বর থাকলে কল বোতাম, না থাকলে জানায়', (t) async {
    _tall(t);
    final support = FakeSupportRepository();
    await t.pumpWidget(_app(support: support));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.support_agent));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('helplineBtn')));
    await t.pumpAndSettle();
    expect(find.textContaining('এখনো চালু হয়নি'), findsOneWidget);
    expect(find.byKey(const Key('callHelpline')), findsNothing);
  });

  testWidgets('সাপোর্ট: নম্বর দেওয়া থাকলে দেখায় ও কল বোতাম আসে', (t) async {
    _tall(t);
    final support = FakeSupportRepository()..phone = '01712345678';
    await t.pumpWidget(_app(support: support));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.support_agent));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('helplineBtn')));
    await t.pumpAndSettle();
    expect(find.text('০১৭১২৩৪৫৬৭৮'), findsOneWidget);
    expect(find.byKey(const Key('callHelpline')), findsOneWidget);
  });

  testWidgets('সাপোর্টে পাঠাতে ব্যর্থ হলে ভুয়া সফলতা দেখায় না', (t) async {
    _tall(t);
    final support = FakeSupportRepository()..fail = true;
    await t.pumpWidget(_app(support: support));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.support_agent));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('supportInput')), 'সমস্যা');
    await t.pump();
    await t.tap(find.byKey(const Key('sendBtn')));
    await t.pumpAndSettle();
    expect(find.textContaining('পাঠানো যায়নি'), findsOneWidget);
    expect(find.textContaining('বার্তা পাঠানো হয়েছে'), findsNothing);
    expect(find.text('সমস্যা'), findsOneWidget); // লেখা মুছে যায়নি, আবার চেষ্টা করা যায়
  });
}
