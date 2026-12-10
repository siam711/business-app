import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/features/push/push_service.dart';

class _FakePush implements PushService {
  int registered = 0, unregistered = 0;
  @override
  Future<void> register() async => registered++;
  @override
  Future<void> unregister() async => unregistered++;
}

void main() {
  testWidgets('ব্যবসা খুললে ফোন একবার নিবন্ধন হয়', (t) async {
    final fake = _FakePush();
    await t.pumpWidget(ProviderScope(
      overrides: [pushServiceProvider.overrideWithValue(fake)],
      child: const MaterialApp(home: PushRegistrar(child: Text('হোম'))),
    ));
    await t.pump();
    expect(find.text('হোম'), findsOneWidget);
    expect(fake.registered, 1);
  });
}
