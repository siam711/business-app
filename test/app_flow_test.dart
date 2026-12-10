import 'package:business_app/app/app.dart';
import 'package:business_app/features/announcements/application/announcement_providers.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/cash/application/cash_providers.dart';
import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/purchases/application/purchases_providers.dart';
import 'package:business_app/features/sales/application/sales_providers.dart';
import 'package:business_app/features/profile/application/profile_providers.dart';
import 'package:business_app/features/profile/domain/profile.dart';
import 'package:business_app/features/reports/application/reports_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_notices_support.dart';
import 'fakes/fake_reports.dart';
import 'fakes/fake_party_repository.dart';
import 'package:business_app/features/backup/application/auto_backup.dart';
import 'package:business_app/features/splash/splash_gate.dart';
import 'fakes/fake_sales_cash.dart';
import 'fakes/fakes.dart';

Widget _app(FakeAuthRepository auth, FakeBusinessRepository biz,
        [FakeProfileRepository? profile]) =>
    ProviderScope(
      overrides: [
        splashDurationProvider.overrideWithValue(Duration.zero),
        autoBackupDelayProvider.overrideWithValue(Duration.zero),
        authRepositoryProvider.overrideWithValue(auth),
        businessRepositoryProvider.overrideWithValue(biz),
        profileRepositoryProvider
            .overrideWithValue(profile ?? FakeProfileRepository()),
        latestAnnouncementProvider.overrideWith((ref) async => null),
        announcementRepositoryProvider.overrideWithValue(FakeAnnouncementRepository([])),
        noticeSeenStoreProvider.overrideWithValue(FakeNoticeSeenStore()),
        reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
        partyRepositoryProvider.overrideWithValue(FakePartyRepository()),
        salesRepositoryProvider.overrideWithValue(FakeSalesRepository()),
        cashRepositoryProvider.overrideWithValue(FakeCashRepository()),
        purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
      ],
      child: const BusinessApp(),
    );

void main() {
  testWidgets('লগইন ছাড়া লগইন স্ক্রিন', (t) async {
    await t.pumpWidget(_app(FakeAuthRepository(), FakeBusinessRepository()));
    await t.pumpAndSettle();
    expect(find.text('আপনার অ্যাকাউন্টে লগইন করুন'), findsOneWidget);
  });

  testWidgets('ভুল ইমেইল হলে ত্রুটি, লগইন হয় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth, FakeBusinessRepository()));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'abc');
    await t.enterText(find.byType(TextFormField).last, '123456');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'লগইন'));
    await t.pumpAndSettle();
    expect(find.text('ইমেইলটি সঠিক নয়'), findsOneWidget);
    expect(auth.currentUserId, isNull);
  });

  testWidgets('লগইনের পর ব্যবসা না থাকলে সেটআপ, তারপর হোম', (t) async {
    final biz = FakeBusinessRepository();
    await t.pumpWidget(_app(FakeAuthRepository(), biz));
    await t.pumpAndSettle();

    await t.enterText(find.byType(TextFormField).first, 'a@b.com');
    await t.enterText(find.byType(TextFormField).last, '123456');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'লগইন'));
    await t.pumpAndSettle();
    expect(find.text('ব্যবসা সেটআপ'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'আলী');
    await t.enterText(fields.at(1), 'আলীর দোকান');
    await t.ensureVisible(find.text(BusinessType.grocery.label));
    await t.tap(find.text(BusinessType.grocery.label));
    await t.pump();
    await t.ensureVisible(find.text('এগিয়ে যান'));
    await t.tap(find.text('এগিয়ে যান'));
    await t.pumpAndSettle();

    // নিশ্চিতকরণ না দেওয়া পর্যন্ত কিছু সংরক্ষিত হয় না
    expect(find.text('নিশ্চিত করুন'), findsOneWidget);
    expect(biz.createCalls, 0);
    await t.tap(find.text('সংরক্ষণ করুন'));
    await t.pumpAndSettle();

    expect(biz.createCalls, 1);
    expect(find.text('আলীর দোকান'), findsWidgets);
    expect(find.text('হোম'), findsWidgets);
  });

  testWidgets('ব্যবসা থাকলে সরাসরি হোম', (t) async {
    final biz = FakeBusinessRepository(const Business(
      id: 'b1',
      ownerName: 'আলী',
      name: 'আলীর দোকান',
      type: BusinessType.pharmacy,
    ));
    await t.pumpWidget(_app(FakeAuthRepository(userId: 'u1'), biz));
    await t.pumpAndSettle();
    expect(find.text('আলীর দোকান'), findsOneWidget);
    expect(find.text('ফার্মেসি'), findsOneWidget);
  });

  testWidgets('সাইনআপে নাম, নম্বর, ইমেইল, পাসওয়ার্ড; নাম সেটআপে বসে যায়',
      (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(
      auth,
      FakeBusinessRepository(),
      FakeProfileRepository(
          const Profile(fullName: 'করিম', phone: '01712345678')),
    ));
    await t.pumpAndSettle();
    // লগইনে শুধু ২টি ঘর
    expect(find.byType(TextFormField), findsNWidgets(2));

    await t.tap(find.text('নতুন? অ্যাকাউন্ট খুলুন'));
    await t.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(4));

    final f = find.byType(TextFormField);
    await t.enterText(f.at(0), 'করিম');
    await t.enterText(f.at(1), '০১৭১২৩৪৫৬৭৮');
    await t.enterText(f.at(2), 'k@b.com');
    await t.enterText(f.at(3), '123456');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'অ্যাকাউন্ট খুলুন'));
    await t.pumpAndSettle();

    expect(auth.lastSignUp,
        {'name': 'করিম', 'phone': '01712345678', 'email': 'k@b.com'});
    expect(find.text('ব্যবসা সেটআপ'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'করিম'), findsOneWidget);
  });

  testWidgets('ভুল নম্বর দিলে সাইনআপ হয় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth, FakeBusinessRepository()));
    await t.pumpAndSettle();
    await t.tap(find.text('নতুন? অ্যাকাউন্ট খুলুন'));
    await t.pumpAndSettle();
    final f = find.byType(TextFormField);
    await t.enterText(f.at(0), 'করিম');
    await t.enterText(f.at(1), '123');
    await t.enterText(f.at(2), 'k@b.com');
    await t.enterText(f.at(3), '123456');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'অ্যাকাউন্ট খুলুন'));
    await t.pumpAndSettle();
    expect(find.textContaining('নম্বরটি সঠিক নয়'), findsOneWidget);
    expect(auth.lastSignUp, isNull);
  });
}
