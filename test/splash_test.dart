import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/features/splash/splash_gate.dart';

void main() {
  testWidgets('স্প্ল্যাশে নাম ও ব্যাজ দেখায়, পরে আসল পাতা আসে', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        splashDurationProvider.overrideWithValue(const Duration(milliseconds: 300)),
      ],
      child: const MaterialApp(
        home: SplashGate(child: Scaffold(body: Text('হোম'))),
      ),
    ));
    expect(find.text('Khatazo'), findsOneWidget);
    expect(find.text('সহজ ও নিরাপদ'), findsOneWidget);
    expect(find.text('হোম'), findsNothing);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('হোম'), findsOneWidget);
    expect(find.text('সহজ ও নিরাপদ'), findsNothing);
  });

  testWidgets('সময় শূন্য হলে স্প্ল্যাশ ছাড়াই পাতা আসে', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [splashDurationProvider.overrideWithValue(Duration.zero)],
      child: const MaterialApp(
        home: SplashGate(child: Scaffold(body: Text('হোম'))),
      ),
    ));
    expect(find.text('হোম'), findsOneWidget);
  });
}
