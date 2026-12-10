import 'dart:typed_data';

import 'package:business_app/features/admin/application/admin_providers.dart';
import 'package:business_app/features/admin/domain/admin.dart';
import 'package:business_app/features/admin/presentation/admin_screen.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAdmin implements AdminRepository {
  bool admin = true;
  final replies = <String, String>{};
  final added = <(String, String?)>[];
  final active = <String, bool>{};
  var support = [
    AdminSupportItem(
        id: 's1',
        fullName: 'রহিম',
        phone: '01712345678',
        message: 'লগইন হচ্ছে না',
        reply: null,
        createdAt: DateTime(2026, 12, 8, 10)),
    AdminSupportItem(
        id: 's2',
        fullName: 'করিম',
        phone: '01812345678',
        message: 'ধন্যবাদ',
        reply: 'স্বাগতম',
        createdAt: DateTime(2026, 12, 7, 10)),
  ];

  @override
  Future<bool> isAdmin() async => admin;
  @override
  Future<AdminOverview> overview() async => const AdminOverview(
      users: 12, businesses: 10, backups: 4, openSupport: 1);
  @override
  Future<List<AdminUser>> users() async => [
        AdminUser(
            id: 'u1',
            fullName: 'রহিম',
            phone: '01712345678',
            email: 'rahim@example.com',
            businessName: 'রহিম স্টোর',
            joinedAt: DateTime(2026, 12, 1),
            lastBackupAt: DateTime(2026, 12, 8)),
        AdminUser(
            id: 'u2',
            fullName: null,
            phone: null,
            email: 'new@example.com',
            businessName: null,
            joinedAt: DateTime(2026, 12, 2),
            lastBackupAt: null),
      ];
  @override
  Future<List<AdminSupportItem>> supportList() async => support;
  @override
  Future<void> reply(String id, String text) async => replies[id] = text;
  @override
  Future<List<AdminNotice>> notices() async => [
        AdminNotice(
            id: 'n1',
            title: 'নতুন সুবিধা',
            body: 'ব্যাকআপ এসেছে',
            active: true,
            createdAt: DateTime(2026, 12, 8)),
      ];
  @override
  Future<void> addNotice(String title, String? body) async =>
      added.add((title, body));

  final sentTo = <(String?, String, String?, bool)>[];
  PushResult pushResult = const PushResult(pushed: true, sent: 2, devices: 2);
  @override
  Future<PushResult> sendNotification(
      {String? userId, required String title, String? body, required bool push}) async {
    sentTo.add((userId, title, body, push));
    if (userId == null) added.add((title, body));
    return push ? pushResult : const PushResult();
  }
  @override
  Future<void> setNoticeActive(String id, bool a) async => active[id] = a;

  var bannerList = [
    const AdminBanner(
        id: 'b1', imageUrl: 'https://x.test/a.jpg', title: 'বিকাশ', linkUrl: 'https://bkash.test', active: true),
    const AdminBanner(
        id: 'b2', imageUrl: 'https://x.test/b.jpg', title: null, linkUrl: null, active: true),
  ];
  final addedBanners = <(int, String?, String?)>[];
  final bannerActive = <String, bool>{};
  final deletedBanners = <String>[];
  final moves = <(String, bool)>[];
  @override
  Future<List<AdminBanner>> banners() async => bannerList;
  @override
  Future<void> addBanner(Uint8List bytes, {String? title, String? link}) async =>
      addedBanners.add((bytes.length, title, link));
  @override
  Future<void> setBannerActive(String id, bool a) async => bannerActive[id] = a;
  @override
  Future<void> deleteBanner(String id) async => deletedBanners.add(id);
  @override
  Future<void> moveBanner(String id, {required bool up}) async =>
      moves.add((id, up));
}

// ১x১ ছোট বৈধ PNG ছবি
const _png = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xFF, 0xFF, 0x3F,
  0x00, 0x05, 0xFE, 0x02, 0xFE, 0xA7, 0x35, 0x81, 0x84, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
  0x44, 0xAE, 0x42, 0x60, 0x82,
];

/// ৬টি ট্যাবে সব দেখা যায় না; আগে দৃশ্যে এনে চাপি।
Future<void> _tab(WidgetTester t, String name) async {
  await t.ensureVisible(find.text(name));
  await t.pumpAndSettle();
  await t.tap(find.text(name));
  await t.pumpAndSettle();
}

void main() {
  Future<FakeAdmin> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final fake = FakeAdmin();
    await t.pumpWidget(ProviderScope(
      overrides: [
        adminRepositoryProvider.overrideWithValue(fake),
        bannerImagePickerProvider.overrideWithValue(() async => Uint8List.fromList(_png)),
      ],
      child: const MaterialApp(home: AdminScreen()),
    ));
    await t.pumpAndSettle();
    return fake;
  }

  testWidgets('সারসংক্ষেপে সংখ্যা দেখায়', (t) async {
    await pump(t);
    expect(find.text('মোট গ্রাহক (অ্যাকাউন্ট)'), findsOneWidget);
    expect(find.text('১২'), findsOneWidget);
    expect(find.text('উত্তরের অপেক্ষায় সাপোর্ট'), findsOneWidget);
  });

  testWidgets('গ্রাহক তালিকায় নাম, ব্যবসা, ইমেইল', (t) async {
    await pump(t);
    await t.ensureVisible(find.text('গ্রাহক'));
    await t.pumpAndSettle();
    await t.tap(find.text('গ্রাহক'));
    await t.pumpAndSettle();
    expect(find.textContaining('রহিম স্টোর'), findsOneWidget);
    expect(find.textContaining('rahim@example.com'), findsOneWidget);
    expect(find.text('ব্যবসা খোলেনি', skipOffstage: false), findsNothing);
    expect(find.textContaining('ব্যবসা খোলেনি'), findsOneWidget);
  });

  testWidgets('নোটিশ: শিরোনাম ছাড়া পাঠানো যায় না, দিলে যায়', (t) async {
    final fake = await pump(t);
    await _tab(t, 'নোটিশ');
    await t.pumpAndSettle();
    expect(find.text('নতুন সুবিধা'), findsOneWidget);
    await t.tap(find.text('নতুন নোটিশ'));
    await t.pumpAndSettle();
    await t.tap(find.text('সবাইকে পাঠান'));
    await t.pumpAndSettle();
    expect(find.text('শিরোনাম লিখুন'), findsOneWidget);
    expect(fake.added, isEmpty);
    await t.enterText(find.byType(TextField).first, 'ছুটির খবর');
    await t.pump();
    await t.tap(find.text('সবাইকে পাঠান'));
    await t.pumpAndSettle();
    expect(fake.added.single.$1, 'ছুটির খবর');
  });

  testWidgets('নোটিশ: ফোনের সুইচ বন্ধ রাখলে শুধু ইনবক্সে যায়', (t) async {
    final fake = await pump(t);
    await _tab(t, 'নোটিশ');
    await t.tap(find.text('নতুন নোটিশ'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'শুধু ইনবক্স');
    await t.tap(find.text('ফোনের নোটিফিকেশনেও পাঠান'));
    await t.pump();
    await t.tap(find.text('সবাইকে পাঠান'));
    await t.pumpAndSettle();
    expect(fake.sentTo.single, (null, 'শুধু ইনবক্স', '', false));
    expect(find.text('ইনবক্সে পাঠানো হয়েছে'), findsOneWidget);
  });

  testWidgets('গ্রাহক চেপে নির্দিষ্ট একজনকে নোটিফিকেশন পাঠানো যায়', (t) async {
    final fake = await pump(t);
    await _tab(t, 'গ্রাহক');
    await t.tap(find.text('রহিম'));
    await t.pumpAndSettle();
    await t.tap(find.text('নোটিফিকেশন পাঠান'));
    await t.pumpAndSettle();
    expect(find.text('রহিম-কে নোটিফিকেশন'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'আপনার পেমেন্ট পেয়েছি');
    await t.tap(find.text('পাঠান'));
    await t.pumpAndSettle();
    expect(fake.sentTo.single.$1, 'u1');
    expect(fake.sentTo.single.$2, 'আপনার পেমেন্ট পেয়েছি');
    expect(fake.sentTo.single.$4, true);
    expect(find.text('ইনবক্সে গেছে, ২টি ফোনে পাঠানো হয়েছে'), findsOneWidget);
  });

  testWidgets('ফোন নিবন্ধিত না থাকলে জানায়', (t) async {
    final fake = await pump(t);
    fake.pushResult = const PushResult(pushed: true, devices: 0);
    await _tab(t, 'নোটিশ');
    await t.tap(find.text('নতুন নোটিশ'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'খবর');
    await t.tap(find.text('সবাইকে পাঠান'));
    await t.pumpAndSettle();
    expect(find.text('ইনবক্সে গেছে, কিন্তু কোনো ফোন এখনো নিবন্ধিত নয়'), findsOneWidget);
  });

  testWidgets('নোটিশ সুইচ বন্ধ করলে নিষ্ক্রিয় হয়', (t) async {
    final fake = await pump(t);
    await _tab(t, 'নোটিশ');
    await t.pumpAndSettle();
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(fake.active['n1'], false);
  });

  testWidgets('সাপোর্ট: উত্তর দিলে সংরক্ষণ হয়', (t) async {
    final fake = await pump(t);
    await _tab(t, 'সাপোর্ট');
    await t.pumpAndSettle();
    expect(find.text('লগইন হচ্ছে না'), findsOneWidget);
    expect(find.textContaining('উত্তর: স্বাগতম'), findsOneWidget);
    await t.tap(find.text('লগইন হচ্ছে না'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'পাসওয়ার্ড রিসেট করুন');
    await t.pump();
    await t.tap(find.text('উত্তর পাঠান'));
    await t.pumpAndSettle();
    expect(fake.replies['s1'], 'পাসওয়ার্ড রিসেট করুন');
  });

  testWidgets('ব্যানার ট্যাব: তালিকা, সুইচ, ওঠা-নামা, মোছা (নিশ্চিত করে)', (t) async {
    final fake = await pump(t);
    await _tab(t, 'ব্যানার');
    await t.pumpAndSettle();
    expect(find.text('বিকাশ'), findsOneWidget);
    expect(find.text('ব্যানার ২'), findsOneWidget);
    // প্রথমটির "উপরে" বন্ধ, শেষটির "নিচে" বন্ধ
    expect(t.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.arrow_upward).first).onPressed, isNull);
    await t.tap(find.widgetWithIcon(IconButton, Icons.arrow_downward).first);
    await t.pumpAndSettle();
    expect(fake.moves.single, ('b1', false));
    await t.tap(find.byType(Switch).first);
    await t.pumpAndSettle();
    expect(fake.bannerActive['b1'], false);
    await t.tap(find.widgetWithIcon(IconButton, Icons.delete_outline).last);
    await t.pumpAndSettle();
    expect(find.text('ব্যানার মুছবেন?'), findsOneWidget);
    await t.tap(find.text('না'));
    await t.pumpAndSettle();
    expect(fake.deletedBanners, isEmpty);
    await t.tap(find.widgetWithIcon(IconButton, Icons.delete_outline).last);
    await t.pumpAndSettle();
    await t.tap(find.text('হ্যাঁ, মুছুন'));
    await t.pumpAndSettle();
    expect(fake.deletedBanners, ['b2']);
  });

  testWidgets('ব্যানার যোগ: ছবি বেছে লিংক দিয়ে যোগ; ভুল লিংকে বন্ধ', (t) async {
    final fake = await pump(t);
    await _tab(t, 'ব্যানার');
    await t.pumpAndSettle();
    await t.tap(find.text('নতুন ব্যানার'));
    await t.pumpAndSettle();
    expect(find.text('যোগ করুন'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'http://insecure.test');
    await t.pump();
    await t.tap(find.text('যোগ করুন'));
    await t.pumpAndSettle();
    expect(find.text('লিংক https:// দিয়ে শুরু হতে হবে'), findsOneWidget);
    expect(fake.addedBanners, isEmpty);
    await t.enterText(find.byType(TextField).last, 'https://nagad.test/offer');
    await t.pump();
    await t.tap(find.text('যোগ করুন'));
    await t.pumpAndSettle();
    expect(fake.addedBanners.single.$1, _png.length);
    expect(fake.addedBanners.single.$3, 'https://nagad.test/offer');
  });

  testWidgets('অ্যাডমিন না হলে isAdminProvider false', (t) async {
    final fake = FakeAdmin()..admin = false;
    final c = ProviderContainer(
        overrides: [
      adminRepositoryProvider.overrideWithValue(fake),
      currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
    ]);
    addTearDown(c.dispose);
    await c.read(currentUserIdProvider.future); // আগে ব্যবহারকারী ঠিক হোক
    expect(await c.read(isAdminProvider.future), isFalse);
  });
}
