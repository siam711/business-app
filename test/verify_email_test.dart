import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/auth/data/supabase_auth_repository.dart';
import 'package:business_app/features/auth/presentation/auth_screen.dart';
import 'package:business_app/features/auth/presentation/verify_email_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes/fakes.dart';

Widget _app(FakeAuthRepository auth) => ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const MaterialApp(home: AuthScreen()),
    );

Future<void> _enter(WidgetTester t, String label, String text) async {
  final f = find.widgetWithText(TextFormField, label);
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump();
}

Future<void> _signUp(WidgetTester t) async {
  await t.tap(find.text('নতুন? অ্যাকাউন্ট খুলুন'));
  await t.pumpAndSettle();
  await _enter(t, 'আপনার নাম', 'রহিম');
  await _enter(t, 'মোবাইল নম্বর', '01712345678');
  await _enter(t, 'ইমেইল', 'rahim@example.com');
  await _enter(t, 'পাসওয়ার্ড', 'secret123');
  await t.tap(find.text('অ্যাকাউন্ট খুলুন').last);
  await t.pumpAndSettle();
}

void main() {
  test('ইমেইল-যাচাই-বাকি ত্রুটি আলাদা করে চেনা যায়', () {
    final e = translateAuthError(
        const AuthException('Email not confirmed', code: 'email_not_confirmed'));
    expect(e, isA<EmailNotConfirmedException>());
  });

  testWidgets('নতুন অ্যাকাউন্ট খুললে কোড বসানোর পাতা আসে, লগইন হয়নি', (t) async {
    final auth = FakeAuthRepository()..signUpNeedsCode = true;
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _signUp(t);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(find.text('rahim@example.com'), findsOneWidget);
    expect(auth.currentUserId, isNull);
  });

  testWidgets('ভুল কোডে যাচাই হয় না, সঠিক কোডে লগইন হয়', (t) async {
    final auth = FakeAuthRepository()..signUpNeedsCode = true;
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _signUp(t);

    await t.enterText(find.byKey(const Key('verifyCode')), '999999');
    await t.tap(find.text('যাচাই করুন'));
    await t.pumpAndSettle();
    expect(find.textContaining('কোডটি ভুল'), findsOneWidget);
    expect(auth.currentUserId, isNull);

    await t.enterText(find.byKey(const Key('verifyCode')), '১২৩৪৫৬');
    await t.tap(find.text('যাচাই করুন'));
    await t.pumpAndSettle();
    expect(auth.lastVerified, 'rahim@example.com');
    expect(auth.currentUserId, 'u1');
    expect(find.byType(VerifyEmailScreen), findsNothing);
  });

  testWidgets('"আবার কোড পাঠান" নতুন কোড পাঠায়', (t) async {
    final auth = FakeAuthRepository()..signUpNeedsCode = true;
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _signUp(t);
    await t.tap(find.byKey(const Key('resendCode')));
    await t.pumpAndSettle();
    expect(auth.resent, ['rahim@example.com']);
    expect(find.textContaining('নতুন কোড পাঠানো হয়েছে'), findsOneWidget);
  });

  testWidgets('যাচাই না করা অ্যাকাউন্টে লগইন করতে গেলে কোড পাঠিয়ে যাচাইয়ের পাতায় নেয়', (t) async {
    final auth = FakeAuthRepository()..unconfirmedOnSignIn = true;
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _enter(t, 'ইমেইল', 'old@example.com');
    await _enter(t, 'পাসওয়ার্ড', 'secret123');
    await t.tap(find.text('লগইন').last);
    await t.pumpAndSettle();
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(auth.resent, ['old@example.com']);
    expect(find.textContaining('নতুন কোড পাঠানো হয়েছে'), findsOneWidget);
  });

  testWidgets('কোড ফাঁকা বা ছোট হলে যাচাই হয় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const MaterialApp(home: VerifyEmailScreen(email: 'a@b.com')),
    ));
    await t.tap(find.text('যাচাই করুন'));
    await t.pumpAndSettle();
    expect(find.text('ইমেইলে পাওয়া কোড লিখুন'), findsOneWidget);
    expect(auth.lastVerified, isNull);
  });
}
