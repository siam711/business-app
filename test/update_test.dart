import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/features/update/update_gate.dart';
import 'package:business_app/features/update/update_info.dart';

class _Fake implements UpdateChecker {
  _Fake(this.info);
  final UpdateInfo? info;
  int? asked;
  @override
  Future<UpdateInfo?> newerThan(int b) async {
    asked = b;
    return info != null && info!.build > b ? info : null;
  }
}

Widget _app(_Fake f, int current) => ProviderScope(
      overrides: [
        updateCheckerProvider.overrideWithValue(f),
        currentBuildProvider.overrideWithValue(current),
      ],
      child: const MaterialApp(
        home: UpdateGate(child: Scaffold(body: Text('হোম'))),
      ),
    );

void main() {
  versionTextTests();
  test('রিলিজ থেকে build ও ডাউনলোড লিংক পড়ে', () {
    final i = parseUpdate({
      'body': 'পরীক্ষামূলক সংস্করণ। build=57',
      'assets': [
        {'browser_download_url': 'https://x/khatazo.apk'}
      ],
    });
    expect(i?.build, 57);
    expect(i?.url, 'https://x/khatazo.apk');
    expect(parseUpdate({'body': 'কিছু নেই'}), isNull);
  });

  testWidgets('নতুন সংস্করণ থাকলে আপডেটের ডায়ালগ আসে', (t) async {
    await t.pumpWidget(_app(
        _Fake(const UpdateInfo(build: 9, url: 'https://x/a.apk')), 5));
    await t.pumpAndSettle();
    expect(find.text('নতুন আপডেট এসেছে'), findsOneWidget);
    await t.tap(find.text('পরে'));
    await t.pumpAndSettle();
    expect(find.text('নতুন আপডেট এসেছে'), findsNothing);
    expect(find.text('হোম'), findsOneWidget);
  });

  testWidgets('সংস্করণ একই বা নতুন না হলে ডায়ালগ আসে না', (t) async {
    await t.pumpWidget(_app(
        _Fake(const UpdateInfo(build: 5, url: 'https://x/a.apk')), 5));
    await t.pumpAndSettle();
    expect(find.text('নতুন আপডেট এসেছে'), findsNothing);
  });
}

void versionTextTests() {
  test('version.txt থেকে সংখ্যা পড়ে', () {
    expect(parseVersionText('64\n')?.build, 64);
    expect(parseVersionText('abc'), isNull);
    expect(parseVersionText(''), isNull);
  });
}
