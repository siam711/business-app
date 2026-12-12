import 'dart:io';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/parties/presentation/party_detail_screen.dart';
import 'package:business_app/features/security/pin_dialogs.dart';
import 'package:business_app/features/security/pin_settings_screen.dart';
import 'package:business_app/features/security/pin_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_party_repository.dart';
import 'fakes/fakes.dart';

const _biz = Business(id: 'b1', ownerName: 'আলী', name: 'আলীর দোকান', type: BusinessType.grocery);

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('pin_test');
    LocalCache.init(dir);
  });
  tearDown(() {
    LocalCache.reset();
    dir.deleteSync(recursive: true);
  });

  group('PinStore', () {
    test('পিন সেট, ঠিক/ভুল যাচাই; পিন সরাসরি ফাইলে থাকে না', () {
      final s = PinStore('u1');
      expect(s.hasPin, isFalse);
      s.setPin('1234');
      expect(s.hasPin, isTrue);
      expect(s.check('0000'), PinResult.wrong);
      expect(s.check('1234'), PinResult.ok);
      final raw = LocalCache.read('pin_u1')!;
      expect(raw.contains('1234'), isFalse);
    });

    test('৪ সংখ্যা ছাড়া পিন নেয় না', () {
      final s = PinStore('u1');
      expect(() => s.setPin('12'), throwsArgumentError);
      expect(() => s.setPin('12345'), throwsArgumentError);
      expect(() => s.setPin('12ab'), throwsArgumentError);
      expect(PinStore.isValidPin('0123'), isTrue);
    });

    test('৫ বার ভুলে ৫ মিনিট আটকায়, সময় পেরোলে আবার চলে; ঠিক হলে গণনা শূন্য', () {
      var now = DateTime(2026, 12, 12, 9);
      final s = PinStore('u1', now: () => now)..setPin('1234');
      for (var i = 0; i < 4; i++) {
        expect(s.check('0000'), PinResult.wrong);
      }
      expect(s.triesLeft, 1);
      expect(s.check('0000'), PinResult.locked);
      expect(s.lockRemaining, isNotNull);
      expect(s.check('1234'), PinResult.locked); // আটকে থাকলে ঠিক পিনও চলে না
      now = now.add(const Duration(minutes: 6));
      expect(s.lockRemaining, isNull);
      expect(s.check('1234'), PinResult.ok);
      expect(s.triesLeft, 5);
    });

    test('একেক অ্যাকাউন্টের পিন আলাদা', () {
      PinStore('u1').setPin('1111');
      expect(PinStore('u2').hasPin, isFalse);
      PinStore('u2').setPin('2222');
      expect(PinStore('u1').check('1111'), PinResult.ok);
      expect(PinStore('u2').check('1111'), PinResult.wrong);
    });
  });

  group('কাস্টমার মোছা', () {
    late FakePartyRepository repo;
    late FakeAuthRepository auth;

    Future<void> open(WidgetTester t) async {
      repo = FakePartyRepository();
      auth = FakeAuthRepository(userId: 'u1');
      final p = await repo.add(kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 0);
      await t.pumpWidget(ProviderScope(
        overrides: [
          partyRepositoryProvider.overrideWithValue(repo),
          authRepositoryProvider.overrideWithValue(auth),
          myBusinessProvider.overrideWith((ref) async => _biz),
        ],
        child: MaterialApp(home: PartyDetailScreen(partyId: p.id)),
      ));
      await t.pumpAndSettle();
    }

    Future<void> startArchive(WidgetTester t) async {
      await t.tap(find.byType(PopupMenuButton<String>));
      await t.pumpAndSettle();
      await t.tap(find.text('তালিকা থেকে সরান'));
      await t.pumpAndSettle();
      await t.tap(find.text('হ্যাঁ, সরান'));
      await t.pumpAndSettle();
    }

    testWidgets('পিন না থাকলে আগে সেট করতে বলে, তারপর মোছে', (t) async {
      await open(t);
      await startArchive(t);
      expect(find.text('নিরাপত্তা পিন সেট করুন'), findsOneWidget);
      expect(repo.count, 1);
      await t.enterText(find.byKey(const Key('pinNew')), '১২৩৪');
      await t.enterText(find.byKey(const Key('pinConfirm')), '1234');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(PinStore('u1').check('1234'), PinResult.ok);
      expect(repo.count, 0);
    });

    testWidgets('দুটো পিন না মিললে বা ৪ সংখ্যা না হলে সেট হয় না', (t) async {
      await open(t);
      await startArchive(t);
      await t.enterText(find.byKey(const Key('pinNew')), '1234');
      await t.enterText(find.byKey(const Key('pinConfirm')), '1235');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(find.text('দুটো পিন মিলছে না।'), findsOneWidget);
      await t.enterText(find.byKey(const Key('pinNew')), '12');
      await t.enterText(find.byKey(const Key('pinConfirm')), '12');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(find.text('পিন ঠিক ৪টি সংখ্যার হতে হবে।'), findsOneWidget);
      expect(PinStore('u1').hasPin, isFalse);
      expect(repo.count, 1);
    });

    testWidgets('পিন সেট থাকলে: ভুল পিনে মোছে না, ঠিক পিনে মোছে', (t) async {
      PinStore('u1').setPin('4321');
      await open(t);
      await startArchive(t);
      expect(find.text('পিন দিন'), findsOneWidget);
      await t.enterText(find.byKey(const Key('pinField')), '0000');
      await t.tap(find.byKey(const Key('pinOk')));
      await t.pumpAndSettle();
      expect(find.textContaining('পিন ভুল'), findsOneWidget);
      expect(repo.count, 1);
      await t.enterText(find.byKey(const Key('pinField')), '৪৩২১');
      await t.tap(find.byKey(const Key('pinOk')));
      await t.pumpAndSettle();
      expect(repo.count, 0);
    });

    testWidgets('বাদ দিলে মোছে না', (t) async {
      PinStore('u1').setPin('4321');
      await open(t);
      await startArchive(t);
      await t.tap(find.text('বাদ'));
      await t.pumpAndSettle();
      expect(repo.count, 1);
    });

    testWidgets('পিন ভুলে গেলে: ভুল পাসওয়ার্ডে রিসেট হয় না, ঠিক পাসওয়ার্ডে নতুন পিন বসে ও মোছা হয়', (t) async {
      PinStore('u1').setPin('4321');
      await open(t);
      await startArchive(t);
      await t.tap(find.byKey(const Key('pinForgot')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pwField')), 'wrong');
      await t.tap(find.byKey(const Key('pwOk')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pwError')), findsOneWidget);
      expect(find.byKey(const Key('pinNew')), findsNothing);

      await t.enterText(find.byKey(const Key('pwField')), 'correct1');
      await t.tap(find.byKey(const Key('pwOk')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pinNew')), '7777');
      await t.enterText(find.byKey(const Key('pinConfirm')), '7777');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(PinStore('u1').check('4321'), PinResult.wrong);
      expect(PinStore('u1').check('7777'), PinResult.ok);
      expect(repo.count, 0);
    });

    testWidgets('৫ বার ভুল দিলে আটকে যায়', (t) async {
      PinStore('u1').setPin('4321');
      await open(t);
      await startArchive(t);
      for (var i = 0; i < 5; i++) {
        await t.enterText(find.byKey(const Key('pinField')), '0000');
        await t.tap(find.byKey(const Key('pinOk')));
        await t.pumpAndSettle();
      }
      expect(find.textContaining('অনেকবার ভুল হয়েছে'), findsOneWidget);
      await t.enterText(find.byKey(const Key('pinField')), '4321');
      await t.tap(find.byKey(const Key('pinOk')));
      await t.pumpAndSettle();
      expect(repo.count, 1);
    });
  });

  group('নিরাপত্তা পিন পাতা', () {
    Future<FakeAuthRepository> openSettings(WidgetTester t) async {
      final auth = FakeAuthRepository(userId: 'u1');
      await t.pumpWidget(ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: const MaterialApp(home: PinSettingsScreen()),
      ));
      await t.pumpAndSettle();
      return auth;
    }

    testWidgets('সেট করা, বদলানো (আগের পিন লাগে) ও রিসেট', (t) async {
      await openSettings(t);
      expect(find.text('এখনো পিন সেট করা নেই।'), findsOneWidget);
      await t.tap(find.byKey(const Key('pinSetBtn')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pinNew')), '1111');
      await t.enterText(find.byKey(const Key('pinConfirm')), '1111');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(find.text('আপনার পিন সেট করা আছে।'), findsOneWidget);

      // বদলানো: আগের পিন চায়
      await t.tap(find.byKey(const Key('pinChangeBtn')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pinField')), '1111');
      await t.tap(find.byKey(const Key('pinOk')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pinNew')), '2222');
      await t.enterText(find.byKey(const Key('pinConfirm')), '2222');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(PinStore('u1').check('2222'), PinResult.ok);

      // রিসেট: পাসওয়ার্ড দিয়ে
      await t.tap(find.byKey(const Key('pinResetBtn')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pwField')), 'correct1');
      await t.tap(find.byKey(const Key('pwOk')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pinNew')), '3333');
      await t.enterText(find.byKey(const Key('pinConfirm')), '3333');
      await t.tap(find.byKey(const Key('pinSave')));
      await t.pumpAndSettle();
      expect(PinStore('u1').check('3333'), PinResult.ok);
    });

    testWidgets('বদলাতে ভুল আগের পিন দিলে নতুন পিনের ধাপ আসে না', (t) async {
      PinStore('u1').setPin('1111');
      await openSettings(t);
      await t.tap(find.byKey(const Key('pinChangeBtn')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pinField')), '9999');
      await t.tap(find.byKey(const Key('pinOk')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pinNew')), findsNothing);
      expect(PinStore('u1').check('1111'), PinResult.ok);
    });
  });
}
