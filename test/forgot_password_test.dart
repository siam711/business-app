import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/auth/presentation/auth_screen.dart';
import 'package:business_app/features/auth/presentation/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fakes.dart';

Widget _app(FakeAuthRepository auth) => ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const MaterialApp(home: AuthScreen()),
    );

Future<void> _openForgot(WidgetTester t) async {
  await t.tap(find.text('পাসওয়ার্ড ভুলে গেছেন?'));
  await t.pumpAndSettle();
}

Future<void> _enter(WidgetTester t, String label, String text) async {
  final f = find.widgetWithText(TextFormField, label);
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump();
}

void main() {
  test('কোড যাচাই', () {
    expect(validateResetCode(''), isNotNull);
    expect(validateResetCode('12ab56'), isNotNull);
    expect(validateResetCode('12345'), isNotNull);
    expect(validateResetCode('123456'), isNull);
    expect(validateResetCode('১২৩৪৫৬'), isNull);
    expect(normalizeCode(' ১২৩ ৪৫৬ '), '123456');
  });

  testWidgets('সাইন-আপ মোডে "ভুলে গেছেন" লিংক নেই', (t) async {
    await t.pumpWidget(_app(FakeAuthRepository()));
    await t.pumpAndSettle();
    expect(find.text('পাসওয়ার্ড ভুলে গেছেন?'), findsOneWidget);
    await t.tap(find.text('নতুন? অ্যাকাউন্ট খুলুন'));
    await t.pumpAndSettle();
    expect(find.text('পাসওয়ার্ড ভুলে গেছেন?'), findsNothing);
  });

  testWidgets('ভুল ইমেইলে কোড পাঠায় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _openForgot(t);
    await _enter(t, 'ইমেইল', 'abc');
    await t.tap(find.text('কোড পাঠান'));
    await t.pumpAndSettle();
    expect(find.text('ইমেইলটি সঠিক নয়'), findsOneWidget);
    expect(auth.sentCodes, isEmpty);
  });

  testWidgets('পুরো ধাপ: কোড চাওয়া → কোড ও নতুন পাসওয়ার্ড → লগইন', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _openForgot(t);
    await _enter(t, 'ইমেইল', 'ali@example.com');
    await t.tap(find.text('কোড পাঠান'));
    await t.pumpAndSettle();
    expect(auth.sentCodes, ['ali@example.com']);
    expect(find.text('পাসওয়ার্ড বদলান'), findsOneWidget);

    await _enter(t, 'ইমেইলে পাওয়া কোড', '১২৩৪৫৬'); // বাংলা অঙ্কও চলে
    await _enter(t, 'নতুন পাসওয়ার্ড', 'newpass1');
    await _enter(t, 'নতুন পাসওয়ার্ড আবার লিখুন', 'newpass1');
    await t.ensureVisible(find.text('পাসওয়ার্ড বদলান'));
    await t.tap(find.text('পাসওয়ার্ড বদলান'));
    await t.pumpAndSettle();
    expect(auth.lastReset, {'email': 'ali@example.com', 'password': 'newpass1'});
    expect(auth.currentUserId, 'u1');
  });

  testWidgets('দুটো পাসওয়ার্ড না মিললে বদলায় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _openForgot(t);
    await _enter(t, 'ইমেইল', 'ali@example.com');
    await t.tap(find.text('কোড পাঠান'));
    await t.pumpAndSettle();
    await _enter(t, 'ইমেইলে পাওয়া কোড', '123456');
    await _enter(t, 'নতুন পাসওয়ার্ড', 'newpass1');
    await _enter(t, 'নতুন পাসওয়ার্ড আবার লিখুন', 'different');
    await t.ensureVisible(find.text('পাসওয়ার্ড বদলান'));
    await t.tap(find.text('পাসওয়ার্ড বদলান'));
    await t.pumpAndSettle();
    expect(find.text('দুটো পাসওয়ার্ড মিলছে না'), findsOneWidget);
    expect(auth.lastReset, isNull);
  });

  testWidgets('ভুল কোডে ত্রুটি দেখায়, লগইন হয় না', (t) async {
    final auth = FakeAuthRepository();
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _openForgot(t);
    await _enter(t, 'ইমেইল', 'ali@example.com');
    await t.tap(find.text('কোড পাঠান'));
    await t.pumpAndSettle();
    await _enter(t, 'ইমেইলে পাওয়া কোড', '999999');
    await _enter(t, 'নতুন পাসওয়ার্ড', 'newpass1');
    await _enter(t, 'নতুন পাসওয়ার্ড আবার লিখুন', 'newpass1');
    await t.ensureVisible(find.text('পাসওয়ার্ড বদলান'));
    await t.tap(find.text('পাসওয়ার্ড বদলান'));
    await t.pumpAndSettle();
    expect(find.textContaining('কোডটি ভুল বা মেয়াদ শেষ'), findsOneWidget);
    expect(auth.currentUserId, isNull);
  });

  testWidgets('কোড পাঠাতে ব্যর্থ হলে ত্রুটি, পরের ধাপে যায় না', (t) async {
    final auth = FakeAuthRepository()..failResetCode = true;
    await t.pumpWidget(_app(auth));
    await t.pumpAndSettle();
    await _openForgot(t);
    await _enter(t, 'ইমেইল', 'ali@example.com');
    await t.tap(find.text('কোড পাঠান'));
    await t.pumpAndSettle();
    expect(find.text('ইন্টারনেট নেই।'), findsOneWidget);
    expect(find.text('পাসওয়ার্ড বদলান'), findsNothing);
  });
}
