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
  @override
  Future<void> setNoticeActive(String id, bool a) async => active[id] = a;
}

void main() {
  Future<FakeAdmin> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final fake = FakeAdmin();
    await t.pumpWidget(ProviderScope(
      overrides: [adminRepositoryProvider.overrideWithValue(fake)],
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
    await t.tap(find.text('গ্রাহক'));
    await t.pumpAndSettle();
    expect(find.textContaining('রহিম স্টোর'), findsOneWidget);
    expect(find.textContaining('rahim@example.com'), findsOneWidget);
    expect(find.text('ব্যবসা খোলেনি', skipOffstage: false), findsNothing);
    expect(find.textContaining('ব্যবসা খোলেনি'), findsOneWidget);
  });

  testWidgets('নোটিশ: শিরোনাম ছাড়া পাঠানো যায় না, দিলে যায়', (t) async {
    final fake = await pump(t);
    await t.tap(find.text('নোটিশ'));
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

  testWidgets('নোটিশ সুইচ বন্ধ করলে নিষ্ক্রিয় হয়', (t) async {
    final fake = await pump(t);
    await t.tap(find.text('নোটিশ'));
    await t.pumpAndSettle();
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(fake.active['n1'], false);
  });

  testWidgets('সাপোর্ট: উত্তর দিলে সংরক্ষণ হয়', (t) async {
    final fake = await pump(t);
    await t.tap(find.text('সাপোর্ট'));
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
