import 'dart:convert';
import 'dart:io';

import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/backup/application/backup_providers.dart';
import 'package:business_app/features/backup/application/backup_service.dart';
import 'package:business_app/features/backup/application/data_export.dart';
import 'package:business_app/features/backup/application/photo_backup.dart';
import 'package:business_app/features/backup/data/db_snapshot.dart';
import 'package:business_app/features/backup/domain/backup.dart';
import 'package:business_app/features/backup/presentation/backup_screen.dart';
import 'package:business_app/features/cash/data/drift_cash_repository.dart';
import 'package:business_app/features/cash/domain/cash_txn.dart';
import 'package:business_app/features/parties/data/drift_party_repository.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/products/data/drift_product_repository.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/sales/data/drift_sales_repository.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCloud implements CloudBackupRepository {
  BackupPayload? stored;
  DateTime? at;
  int uploads = 0;
  @override
  Future<BackupInfo?> fetchInfo() async => stored == null
      ? null
      : BackupInfo(
          createdAt: at ?? DateTime(2026, 12, 8, 21, 30),
          sizeBytes: stored!.sizeBytes,
          rowCount: stored!.rowCount,
          schemaVersion: stored!.schemaVersion);
  @override
  Future<void> upload(BackupPayload p) async {
    stored = p;
    uploads++;
  }

  @override
  Future<List<BackupInfo>> list() async {
    final i = await fetchInfo();
    return i == null ? [] : [i];
  }

  @override
  Future<String?> download({String? id}) async => stored?.data;
}

class FakePhotoCloud implements PhotoCloudRepository {
  final files = <String, String>{};
  @override
  Future<Set<String>> uploadedNames() async => files.keys.toSet();
  @override
  Future<void> upload(String name, String base64Data) async => files[name] = base64Data;
  @override
  Future<String?> download(String name) async => files[name];
}

Future<void> fill(AppDatabase db) async {
  final products = DriftProductRepository(db, 'b1');
  final rice = await products.add(
      name: 'চাল',
      unit: ProductUnit.kg,
      salePricePaisa: 12000,
      costPricePaisa: 10000,
      openingStockMilli: 10000);
  final c = await DriftPartyRepository(db, 'b1')
      .add(kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 500);
  final sales = DriftSalesRepository(db, 'b1');
  await sales.confirmSale(partyId: c.id, lines: [
    SaleLineInput(productId: rice.id, qtyMilli: 2000, unitPricePaisa: 12000)
  ], paidPaisa: 10000);
  final cash = DriftCashRepository(db, 'b1');
  await cash.addExpense(amountPaisa: 3000, category: ExpenseCategory.food);
  await db.setMeta('plan_goal', '12345');
}

void main() {
  late AppDatabase a;
  late AppDatabase b;
  setUp(() {
    a = AppDatabase(NativeDatabase.memory());
    b = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });

  test('ব্যাকআপ থেকে খালি ফোনে সব হিসাব ঠিকমতো ফেরে', () async {
    await fill(a);
    final p = await DbSnapshot(a).export();
    expect(p.rowCount, greaterThan(4));

    final n = await DbSnapshot(b).restore(p.data);
    expect(n, p.rowCount);
    expect(await DbSnapshot(b).countRows(), await DbSnapshot(a).countRows());

    final pa = (await DriftProductRepository(a, 'b1').watchAll().first).single;
    final pb = (await DriftProductRepository(b, 'b1').watchAll().first).single;
    expect(pb.name, pa.name);
    expect(pb.salePricePaisa, 12000);
    expect(pb.stockMilli, pa.stockMilli);
    expect(await b.getMeta('plan_goal'), '12345');
    // আবার ব্যাকআপ নিলে একই সংখ্যা
    expect((await DbSnapshot(b).export()).rowCount, p.rowCount);
  });

  test('পুনরুদ্ধারে ফোনের আগের হিসাব মুছে ব্যাকআপেরটা বসে', () async {
    await fill(a);
    final p = await DbSnapshot(a).export();
    await DriftProductRepository(b, 'b1').add(
        name: 'অন্য',
        unit: ProductUnit.piece,
        salePricePaisa: 100,
        costPricePaisa: 50,
        openingStockMilli: 1000);
    await DbSnapshot(b).restore(p.data);
    final names = (await DriftProductRepository(b, 'b1').watchAll().first)
        .map((e) => e.name)
        .toList();
    expect(names, ['চাল']);
  });

  test('নষ্ট ব্যাকআপে ফোনের ডেটা অক্ষত থাকে', () async {
    await fill(b);
    final before = await DbSnapshot(b).countRows();
    await expectLater(
        DbSnapshot(b).restore('এটা-ব্যাকআপ-না'), throwsA(isA<AppException>()));
    expect(await DbSnapshot(b).countRows(), before);
  });

  test('নতুন সংস্করণের ব্যাকআপ ফেরত দেয়, ডেটা অক্ষত', () async {
    await fill(a);
    await fill(b);
    final before = await DbSnapshot(b).countRows();
    // schema সংখ্যা বাড়িয়ে নকল ব্যাকআপ
    final p = await DbSnapshot(a).export();
    final bumped = _withSchema(p.data, 99);
    await expectLater(DbSnapshot(b).restore(bumped),
        throwsA(isA<AppException>().having((e) => e.message, 'msg', contains('আপডেট'))));
    expect(await DbSnapshot(b).countRows(), before);
  });

  test('মাঝপথে ব্যর্থ হলে আগের ডেটা ফেরত (রোলব্যাক)', () async {
    await fill(a);
    await fill(b);
    final before = await DbSnapshot(b).countRows();
    final p = await DbSnapshot(a).export();
    // একটি সারির দৈর্ঘ্য ভেঙে দিই
    final broken = _breakRows(p.data);
    await expectLater(DbSnapshot(b).restore(broken), throwsA(isA<AppException>()));
    expect(await DbSnapshot(b).countRows(), before);
  });

  group('BackupService', () {
    test('খালি ফোনে ব্যাকআপ নেওয়া হয় না', () async {
      final cloud = FakeCloud();
      final svc = BackupService(DbSnapshot(a), cloud);
      await expectLater(svc.backupNow(), throwsA(isA<AppException>()));
      expect(cloud.uploads, 0);
    });

    test('ব্যাকআপ নিয়ে অন্য ফোনে ফেরানো', () async {
      await fill(a);
      final cloud = FakeCloud();
      final n = await BackupService(DbSnapshot(a), cloud).backupNow();
      expect(cloud.uploads, 1);
      final r = await BackupService(DbSnapshot(b), cloud).restoreLatest();
      expect(r, n);
    });

    test('ক্লাউডে ব্যাকআপ না থাকলে ফেরানো যায় না', () async {
      await expectLater(BackupService(DbSnapshot(b), FakeCloud()).restoreLatest(),
          throwsA(isA<AppException>()));
    });
  });

  group('হিসাবের কপি (CSV)', () {
    test('সব ফাইল বানায়, BOM-ছাড়া লেখা ঠিক, টাকা দশমিকে', () async {
      await fill(a);
      final m = await buildExportCsvs(a, 'b1');
      expect(m.keys, containsAll(['কাস্টমার.csv', 'সাপ্লায়ার.csv', 'বাকির-খাতা.csv',
          'বিক্রি.csv', 'কেনা.csv', 'নগদ-খাতা.csv', 'পণ্য.csv']));
      final cust = m['কাস্টমার.csv']!.split('\n');
      expect(cust.length, 2);
      expect(cust[1], contains('রহিম'));
      expect(m['পণ্য.csv'], contains('চাল'));
      expect(m['পণ্য.csv'], contains('120.00'));
      expect(m['নগদ-খাতা.csv'], contains('30.00'));
    });

    test('অন্য ব্যবসার হিসাব আসে না', () async {
      await fill(a);
      final m = await buildExportCsvs(a, 'other');
      expect(m['কাস্টমার.csv']!.split('\n').length, 1);
    });

    test('কমা ও উদ্ধৃতি চিহ্ন ঠিকভাবে এসকেপ হয়', () async {
      await DriftPartyRepository(a, 'b1')
          .add(kind: PartyKind.supplier, name: 'করিম, "বড়" দোকান', openingBalancePaisa: 0);
      final m = await buildExportCsvs(a, 'b1');
      expect(m['সাপ্লায়ার.csv'], contains('"করিম, ""বড়"" দোকান"'));
    });
  });

  group('স্ক্রিন', () {
    Future<void> pump(WidgetTester t, FakeCloud cloud, AppDatabase db) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(
        overrides: [
          cloudBackupRepositoryProvider.overrideWithValue(cloud),
          photoBackupProvider.overrideWithValue(PhotoBackup(
              db, FakePhotoCloud(), () async => Directory.systemTemp)),
          localSnapshotProvider.overrideWithValue(DbSnapshot(db)),
        ],
        child: const MaterialApp(home: BackupScreen()),
      ));
      await t.pump();
      await t.pump();
    }

    testWidgets('ব্যাকআপ না থাকলে বার্তা, ফিরিয়ে আনা বন্ধ', (t) async {
      await pump(t, FakeCloud(), a);
      expect(find.text('এখনো কোনো ব্যাকআপ নেওয়া হয়নি।'), findsOneWidget);
      final restore = t.widget<OutlinedButton>(find.byKey(const Key('restoreBtn')));
      expect(restore.onPressed, isNull);
    });

    testWidgets('নিশ্চিত করে ব্যাকআপ নেওয়া যায়', (t) async {
      await t.runAsync(() => fill(a));
      final cloud = FakeCloud();
      await pump(t, cloud, a);
      await t.tap(find.text('এখনই ব্যাকআপ নিন'));
      await t.pumpAndSettle();
      expect(find.text('ব্যাকআপ নেবেন?'), findsOneWidget);
      await t.tap(find.text('হ্যাঁ, ব্যাকআপ নিন'));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await t.pumpAndSettle();
      expect(cloud.uploads, 1);
      expect(find.textContaining('ব্যাকআপ সম্পন্ন'), findsOneWidget);
    });

    testWidgets('খালি ফোনে ব্যাকআপ চাইলে ত্রুটি বার্তা, আপলোড নয়', (t) async {
      final cloud = FakeCloud();
      await pump(t, cloud, a);
      await t.tap(find.text('এখনই ব্যাকআপ নিন'));
      await t.pumpAndSettle();
      await t.tap(find.text('হ্যাঁ, ব্যাকআপ নিন'));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await t.pumpAndSettle();
      expect(cloud.uploads, 0);
      expect(find.textContaining('খালি ব্যাকআপ নেওয়া হয়নি'), findsOneWidget);
    });

    testWidgets('ফিরিয়ে আনা: সতর্কতা দেখায়, নিশ্চিত হলে ডেটা বসে', (t) async {
      await t.runAsync(() => fill(a));
      final cloud = FakeCloud();
      await t.runAsync(() => BackupService(DbSnapshot(a), cloud).backupNow());
      await pump(t, cloud, b);
      await t.tap(find.text('ব্যাকআপ থেকে ফিরিয়ে আনুন'));
      await t.pumpAndSettle();
      expect(find.text('কোন ব্যাকআপ ফিরিয়ে আনবেন?'), findsOneWidget);
      await t.tap(find.byKey(const Key('version_0')));
      await t.pumpAndSettle();
      expect(find.textContaining('এখনকার সব হিসাব মুছে'), findsOneWidget);
      await t.tap(find.text('হ্যাঁ, ফিরিয়ে আনুন'));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
      await t.pumpAndSettle();
      expect(find.textContaining('ফিরিয়ে আনা হয়েছে'), findsOneWidget);
      final n = await t.runAsync(() => DbSnapshot(b).countRows());
      expect(n, greaterThan(0));
    });
  });
}

String _withSchema(String data, int schema) =>
    _rewrite(data, (m) => m['schema'] = schema);

String _breakRows(String data) => _rewrite(data, (m) {
      final t = (m['tables'] as Map)['products'] as Map;
      (t['rows'] as List).first = [1];
    });

String _rewrite(String data, void Function(Map<String, dynamic>) edit) {
  final m = jsonDecode(utf8.decode(gzip.decode(base64.decode(data))))
      as Map<String, dynamic>;
  edit(m);
  return base64.encode(gzip.encode(utf8.encode(jsonEncode(m))));
}
