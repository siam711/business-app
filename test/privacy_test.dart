import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/features/privacy/privacy_screen.dart';

void main() {
  testWidgets('প্রাইভেসি পাতায় সব অংশ ও ইমেইল দেখায়', (t) async {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: PrivacyScreen()));
    for (final s in privacySections) {
      expect(find.text(s.$1), findsOneWidget);
    }
    expect(find.text('mdsiam7182@gmail.com'), findsOneWidget);
  });
}
