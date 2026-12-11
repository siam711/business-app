import 'dart:io';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/data/business_cache.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/business/presentation/business_switcher_sheet.dart';
import 'package:business_app/features/profile/application/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fakes.dart';

const _a = Business(
    id: 'b1', ownerName: 'আলী', name: 'Mobile Point', type: BusinessType.mobileShop);
const _b = Business(
    id: 'b2', ownerName: 'আলী', name: 'Mobile point 2', type: BusinessType.retail);

class _Host extends ConsumerWidget {
  const _Host();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Column(children: [
          Text('এখন: ${ref.watch(myBusinessProvider).valueOrNull?.name ?? '-'}'),
          TextButton(
            onPressed: () => showBusinessSwitcher(context),
            child: const Text('খুলুন'),
          ),
        ]),
      );
}

void main() {
  late Directory dir;
  late FakeBusinessRepository repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('khz');
    LocalCache.init(dir);
    repo = FakeBusinessRepository(_a)..all.add(_b);
  });
  tearDown(() {
    LocalCache.reset();
    dir.deleteSync(recursive: true);
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        businessRepositoryProvider.overrideWithValue(repo),
        currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        businessSummaryProvider.overrideWith((ref, id) async => id == 'b1'
            ? const BusinessSummary(customers: 50, suppliers: 3, dueToMePaisa: 603100)
            : const BusinessSummary(customers: 1, suppliers: 4, dueToMePaisa: 0)),
      ],
      child: const MaterialApp(home: _Host()),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('খুলুন'));
    await t.pumpAndSettle();
  }

  testWidgets('তালিকা: সংখ্যা, প্রাইমারি ট্যাগ, সারাংশ, বর্তমানে টিক', (t) async {
    await open(t);
    expect(find.text('ব্যবসা সমূহ (২/৫)'), findsOneWidget);
    expect(find.text('Mobile Point'), findsWidgets);
    expect(find.text('Mobile point 2'), findsOneWidget);
    expect(find.text('প্রাইমারি'), findsOneWidget);
    expect(find.text('কাস্টমার ৫০, সাপ্লায়ার ৩ | মোট পাবো ৳৬,০৩১.০০'), findsOneWidget);
    expect(find.text('কাস্টমার ১, সাপ্লায়ার ৪ | মোট পাবো ৳০.০০'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('+ নতুন ব্যবসা'), findsOneWidget);
  });

  testWidgets('অন্য ব্যবসা চাপলে বদলায়, শিট বন্ধ হয়, পছন্দ মনে থাকে', (t) async {
    await open(t);
    expect(find.text('এখন: Mobile Point'), findsOneWidget);
    await t.tap(find.byKey(const Key('biz_b2')));
    await t.pumpAndSettle();
    expect(find.text('এখন: Mobile point 2'), findsOneWidget);
    expect(find.text('ব্যবসা সমূহ (২/৫)'), findsNothing);
    expect(BusinessCache.loadSelected('u1'), 'b2');
  });

  testWidgets('নতুন ব্যবসা: নিশ্চিত করার পর যোগ হয় ও সেটিই খোলে', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('addBusiness')));
    await t.pumpAndSettle();
    expect(find.text('নতুন ব্যবসা'), findsOneWidget);
    expect(find.text('লগআউট'), findsNothing); // বাড়তি ব্যবসায় লগআউট নেই

    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'আলী');
    await t.enterText(fields.at(1), 'নতুন ফার্মেসি');
    await t.ensureVisible(find.text(BusinessType.pharmacy.label));
    await t.tap(find.text(BusinessType.pharmacy.label));
    await t.pump();
    await t.tap(find.text('এগিয়ে যান'));
    await t.pumpAndSettle();
    expect(repo.createCalls, 0); // নিশ্চিত করার আগে নয়
    await t.tap(find.text('সংরক্ষণ করুন'));
    await t.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(repo.all.length, 3);
    expect(find.text('এখন: নতুন ফার্মেসি'), findsOneWidget);
    expect(find.text('ব্যবসা সমূহ (৩/৫)'), findsNothing); // শিটও বন্ধ
  });

  testWidgets('৫টি হলে নতুন ব্যবসা যোগ করা যায় না', (t) async {
    for (var i = 3; i <= 5; i++) {
      repo.all.add(Business(
          id: 'b$i', ownerName: 'আলী', name: 'দোকান $i', type: BusinessType.retail));
    }
    await open(t);
    expect(find.text('ব্যবসা সমূহ (৫/৫)'), findsOneWidget);
    await t.tap(find.byKey(const Key('addBusiness')));
    await t.pumpAndSettle();
    expect(find.text('সর্বোচ্চ ৫টি ব্যবসা খোলা যায়।'), findsOneWidget);
    expect(find.text('নতুন ব্যবসা'), findsNothing);
    expect(repo.createCalls, 0);
  });

  testWidgets('সেটিংস: এখনকার ব্যবসার নাম ও ঠিকানা বদলানো যায়', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('editBusiness')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('editName')), 'Mobile Point Plus');
    await t.enterText(find.byKey(const Key('editAddress')), 'ঢাকা');
    await t.tap(find.text('সংরক্ষণ করুন'));
    await t.pumpAndSettle();
    expect(repo.all.first.name, 'Mobile Point Plus');
    expect(repo.all.first.address, 'ঢাকা');
    expect(find.text('এখন: Mobile Point Plus'), findsOneWidget);
  });
}
