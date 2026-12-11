import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/parties/application/entry_photo.dart';
import 'package:business_app/features/parties/application/party_providers.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/parties/presentation/party_detail_screen.dart';
import 'package:business_app/features/reminders/application/reminder_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_party_repository.dart';

const _biz = Business(
    id: 'b1', ownerName: 'আলী', name: 'আলীর দোকান', type: BusinessType.grocery);

void main() {
  late FakePartyRepository repo;
  late List<Uri> opened;

  Future<void> open(
    WidgetTester t, {
    PartyKind kind = PartyKind.customer,
    String? phone = '01712345678',
    int opening = 50000,
  }) async {
    final p = await repo.add(
        kind: kind, name: 'রহিম', phone: phone, openingBalancePaisa: opening);
    await t.pumpWidget(ProviderScope(
      overrides: [
        partyRepositoryProvider.overrideWithValue(repo),
        myBusinessProvider.overrideWith((ref) async => _biz),
        urlOpenerProvider.overrideWithValue((u) async {
          opened.add(u);
          return true;
        }),
        entryPhotoPickerProvider.overrideWithValue((camera) async => '/tmp/p.jpg'),
      ],
      child: MaterialApp(home: PartyDetailScreen(partyId: p.id)),
    ));
    await t.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester t) async {
    await t.tap(find.byKey(const Key('confirmEntry')));
    await t.pumpAndSettle();
    await t.tap(find.text('হ্যাঁ, সংরক্ষণ করুন'));
    await t.pumpAndSettle();
  }

  setUp(() {
    repo = FakePartyRepository();
    opened = [];
  });

  testWidgets('ফোন নম্বর, পাবো, তাগাদা ও রিপোর্ট বোতাম দেখায়', (t) async {
    await open(t);
    expect(find.byKey(const Key('phoneRow')), findsOneWidget);
    expect(find.text('পাবো '), findsOneWidget);
    expect(find.text('তাগাদা'), findsOneWidget);
    expect(find.text('রিপোর্ট'), findsOneWidget);
    expect(find.text('দিলাম/বেচা'), findsOneWidget);
    expect(find.text('পেলাম'), findsOneWidget);
    expect(find.text('বিবরণ'), findsOneWidget);
  });

  testWidgets('অঙ্ক না দিলে নিশ্চিত বন্ধ; এক ঘরে লিখলে অন্যটি খালি', (t) async {
    await open(t);
    FilledButton btn() =>
        t.widget<FilledButton>(find.byKey(const Key('confirmEntry')));
    expect(btn().onPressed, isNull);
    await t.enterText(find.byKey(const Key('giveField')), '১০০');
    await t.pump();
    expect(btn().onPressed, isNotNull);
    await t.enterText(find.byKey(const Key('getField')), '৫০');
    await t.pump();
    expect(
        t.widget<TextField>(find.byKey(const Key('giveField'))).controller!.text,
        '');
    expect(btn().onPressed, isNotNull);
  });

  testWidgets('দিলাম/বেচা: নিশ্চিত করার আগে সংরক্ষণ নয়, পরে বাকি বাড়ে ও SMS খোলে',
      (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('giveField')), '৫০০');
    await t.enterText(find.byKey(const Key('noteField')), 'চাল');
    await t.pump();
    await t.tap(find.byKey(const Key('confirmEntry')));
    await t.pumpAndSettle();
    expect(find.text('সংরক্ষণ করবেন?'), findsOneWidget);
    await t.tap(find.text('না'));
    await t.pumpAndSettle();
    expect(find.text('৳১,০০০.০০'), findsNothing);
    expect(opened, isEmpty);

    await confirm(t);
    expect(find.text('৳১,০০০.০০'), findsWidgets);
    expect(find.text('বাকিতে দিলাম'), findsOneWidget);
    expect(find.text('সংরক্ষণ হয়েছে'), findsOneWidget);
    expect(opened.single.scheme, 'sms');
    expect(opened.single.toString(), contains('8801712345678'));
    // ফর্ম খালি
    expect(
        t.widget<TextField>(find.byKey(const Key('giveField'))).controller!.text,
        '');
  });

  testWidgets('পেলাম: বাকি কমে; বাকির বেশি হলে ভুলের বার্তা', (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('getField')), '১০০০');
    await t.pump();
    await confirm(t);
    expect(find.text('বাকির চেয়ে বেশি টাকা লেখা যাবে না।'), findsOneWidget);

    await t.enterText(find.byKey(const Key('getField')), '২০০');
    await t.pump();
    await confirm(t);
    expect(find.text('৳৩০০.০০'), findsWidgets);
    expect(find.text('টাকা পেলাম'), findsOneWidget);
  });

  testWidgets('SMS সুইচ বন্ধ থাকলে SMS অ্যাপ খোলে না', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('smsSwitch')));
    await t.pump();
    await t.enterText(find.byKey(const Key('giveField')), '১০০');
    await t.pump();
    await confirm(t);
    expect(opened, isEmpty);
  });

  testWidgets('ফোন নম্বর ছাড়া কাস্টমারে SMS সুইচ চালু করা যায় না', (t) async {
    await open(t, phone: null);
    await t.tap(find.byKey(const Key('smsSwitch')));
    await t.pump();
    expect(find.textContaining('সঠিক মোবাইল নম্বর লাগবে'), findsOneWidget);
    expect(t.widget<Switch>(find.byKey(const Key('smsSwitch'))).value, false);
  });

  testWidgets('প্রোফাইল ছবি: গোল আইকন চেপে গ্যালারি থেকে বসে, সরানো যায়', (t) async {
    await open(t);
    expect(find.byKey(const Key('photoChip')), findsNothing); // লেনদেনে ছবি নেই
    await t.tap(find.byKey(const Key('avatar')));
    await t.pumpAndSettle();
    expect(find.text('ছবি সরান'), findsNothing); // এখনো ছবি নেই
    await t.tap(find.text('গ্যালারি'));
    await t.pumpAndSettle();
    expect(find.byType(ClipOval), findsWidgets); // ছবির জায়গা
    final p = (await repo.watchAll(PartyKind.customer).first).single;
    expect(p.photoPath, '/tmp/p.jpg');

    await t.tap(find.byKey(const Key('avatar')));
    await t.pumpAndSettle();
    await t.tap(find.text('ছবি সরান'));
    await t.pumpAndSettle();
    expect(
        (await repo.watchAll(PartyKind.customer).first).single.photoPath, isNull);
  });

  testWidgets('তারিখের বোতামে ক্যালেন্ডার খোলে', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('dateChip')));
    await t.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('রিপোর্ট: বিবরণ পাতা ও PDF/ছবি শেয়ার বোতাম', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('reportChip')));
    await t.pumpAndSettle();
    expect(find.text('হিসাবের বিবরণ'), findsOneWidget);
    expect(find.text('PDF শেয়ার'), findsOneWidget);
    expect(find.text('ছবি শেয়ার'), findsOneWidget);
    expect(find.textContaining('আলীর দোকান'), findsOneWidget);
  });

  testWidgets('তাগাদা: বাকি থাকলে বার্তার শিট, না থাকলে বার্তা', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('reminderChip')));
    await t.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);
  });

  testWidgets('তাগাদা: বাকি না থাকলে শিট খোলে না', (t) async {
    await open(t, opening: 0);
    await t.tap(find.byKey(const Key('reminderChip')));
    await t.pumpAndSettle();
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.text('এই কাস্টমারের কাছে কোনো বাকি নেই।'), findsOneWidget);
  });

  testWidgets('সাপ্লায়ার: তাগাদা ও SMS নেই, আলাদা ভাষা', (t) async {
    await open(t, kind: PartyKind.supplier, phone: null);
    expect(find.text('তাগাদা'), findsNothing);
    expect(find.byKey(const Key('smsSwitch')), findsNothing);
    expect(find.text('দেবো '), findsOneWidget);
    await t.enterText(find.byKey(const Key('giveField')), '১০০');
    await t.pump();
    await confirm(t);
    expect(find.text('বাকিতে নিলাম'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('মেনু থেকে সমন্বয় ও তালিকা থেকে সরান পাওয়া যায়', (t) async {
    await open(t);
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    expect(find.text('সমন্বয়'), findsOneWidget);
    expect(find.text('তথ্য বদলান'), findsOneWidget);
    expect(find.text('তালিকা থেকে সরান'), findsOneWidget);
  });
}
