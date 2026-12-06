import 'package:business_app/app/app.dart';
import 'package:business_app/core/database/database_providers.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fakes.dart';

Widget _app(FakeAuthRepository auth, FakeBusinessRepository biz) =>
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        businessRepositoryProvider.overrideWithValue(biz),
        launchCountProvider.overrideWith((ref) async => 3),
      ],
      child: const BusinessApp(),
    );

void main() {
  testWidgets('লগইন ছাড়া লগইন স্ক্রিন', (t) async {
    await t.pumpWidget(_app(FakeAuthRepository(), FakeBusinessRepository()));
    await t.pumpAndSettle();
    expect(find.text('লগইন করুন'), findsOneWidget);
  });

  testWidgets('ভুল ইমেইল হলে ত্রুটি, লগইন হয় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth, FakeBusinessRepository()));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'abc');
    await t.enterText(find.byType(TextFormField).last, '123456');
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
    expect(find.textContaining('৩ বার'), findsOneWidget);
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
    expect(find.text('স্বাগতম'), findsOneWidget);
    expect(find.textContaining('ফার্মেসি'), findsOneWidget);
  });
}
