import 'package:business_app/features/banners/application/banner_providers.dart';
import 'package:business_app/features/banners/domain/app_banner.dart';
import 'package:business_app/features/banners/presentation/banner_carousel.dart';
import 'package:business_app/features/reminders/application/reminder_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _three = [
  AppBanner(id: '1', imageUrl: 'https://x.test/1.jpg', linkUrl: 'https://bkash.test/offer'),
  AppBanner(id: '2', imageUrl: 'https://x.test/2.jpg'),
  AppBanner(id: '3', imageUrl: 'https://x.test/3.jpg', linkUrl: 'http://insecure.test'),
];

void main() {
  final opened = <Uri>[];
  setUp(opened.clear);

  Future<void> pump(WidgetTester t, List<AppBanner> banners) => t.pumpWidget(
        ProviderScope(
          overrides: [
            urlOpenerProvider.overrideWithValue((u) async {
              opened.add(u);
              return true;
            }),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: BannerCarousel(banners: banners, interval: const Duration(seconds: 3)),
              ),
            ),
          ),
        ),
      );

  double page(WidgetTester t) =>
      t.widget<PageView>(find.byType(PageView)).controller?.page ?? 0;

  testWidgets('একাধিক ব্যানার নিজে নিজে স্লাইড হয় ও ঘুরে প্রথমে ফেরে', (t) async {
    await pump(t, _three);
    expect(page(t), 0);
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 500));
    expect(page(t), 1);
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 500));
    expect(page(t), 2);
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 500));
    expect(page(t), 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('একটি ব্যানারে স্লাইড বা বিন্দু নেই', (t) async {
    await pump(t, [_three.first]);
    await t.pump(const Duration(seconds: 10));
    expect(page(t), 0);
    expect(find.byType(AnimatedContainer), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('বিন্দু ব্যানার সংখ্যার সমান', (t) async {
    await pump(t, _three);
    expect(find.byType(AnimatedContainer), findsNWidgets(3));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('চাপলে https লিংক খোলে; লিংক না থাকলে বা http হলে কিছু খোলে না', (t) async {
    await pump(t, _three);
    await t.tap(find.byType(PageView));
    await t.pump();
    expect(opened.single.toString(), 'https://bkash.test/offer');
    opened.clear();
    await t.drag(find.byType(PageView), const Offset(-600, 0));
    await t.pumpAndSettle();
    await t.tap(find.byType(PageView));
    await t.pump();
    expect(opened, isEmpty); // ২য়: লিংক নেই
    await t.drag(find.byType(PageView), const Offset(-600, 0));
    await t.pumpAndSettle();
    await t.tap(find.byType(PageView));
    await t.pump();
    expect(opened, isEmpty); // ৩য়: http লিংক বাদ
    await t.pumpWidget(const SizedBox());
  });

  test('ব্যানার আনা ব্যর্থ হলে খালি তালিকা, ত্রুটি নয়', () async {
    final c = ProviderContainer(overrides: [
      bannerRepositoryProvider.overrideWithValue(_Failing()),
    ]);
    addTearDown(c.dispose);
    expect(await c.read(activeBannersProvider.future), isEmpty);
  });
}

class _Failing implements BannerRepository {
  @override
  Future<List<AppBanner>> fetchActive() async => throw Exception('নেট নেই');
}
