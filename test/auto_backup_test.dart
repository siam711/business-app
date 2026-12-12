import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/backup/application/auto_backup.dart';
import 'package:business_app/features/backup/application/backup_service.dart';
import 'package:business_app/features/backup/domain/backup.dart';
import 'package:business_app/features/reminders/domain/txn_sms.dart';

class _Local implements LocalDataSnapshot {
  _Local(this.rows);
  int rows;
  @override
  Future<BackupPayload> export() async =>
      BackupPayload(data: 'x' * 10, rowCount: rows, schemaVersion: 1);
  @override
  Future<int> restore(String data) async => 0;
  @override
  Future<int> countRows() async => rows;
}

class _Cloud implements CloudBackupRepository {
  int? cloudRows;
  int uploads = 0;
  bool fail = false;
  Object? netError; // সেট থাকলে নেট নেই ধরা হয়
  @override
  Future<BackupInfo?> fetchInfo() async {
    if (netError != null) throw netError!;
    return _info();
  }

  BackupInfo? _info() => cloudRows == null
      ? null
      : BackupInfo(createdAt: DateTime(2026), sizeBytes: 1, rowCount: cloudRows!, schemaVersion: 1);
  @override
  Future<void> upload(BackupPayload p) async {
    if (netError != null) throw netError!;
    if (fail) throw Exception('x');
    uploads++;
  }

  @override
  Future<List<BackupInfo>> list() async => [];

  @override
  Future<String?> download({String? id}) async => null;
}

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ab');
    LocalCache.init(dir);
  });
  tearDown(() {
    LocalCache.reset();
    dir.deleteSync(recursive: true);
  });

  AutoBackupService svc(_Local l, _Cloud c, DateTime Function() now) =>
      AutoBackupService(BackupService(l, c), c, l, now: now);

  test('প্রথমবার ব্যাকআপ নেয়, ৪ ঘণ্টার মধ্যে আবার নেয় না', () async {
    var t = DateTime(2026, 12, 10, 9);
    final c = _Cloud();
    final s = svc(_Local(5), c, () => t);
    expect(await s.runIfDue(), AutoBackupOutcome.done);
    expect(c.uploads, 1);
    t = t.add(const Duration(hours: 3));
    expect(await s.runIfDue(), AutoBackupOutcome.notDue);
    t = t.add(const Duration(hours: 1, minutes: 5));
    expect(await s.runIfDue(), AutoBackupOutcome.done);
    expect(c.uploads, 2);
  });

  test('বন্ধ থাকলে নেয় না', () async {
    AutoBackupPrefs.enabled = false;
    final c = _Cloud();
    expect(await svc(_Local(5), c, DateTime.now).runIfDue(), AutoBackupOutcome.off);
    expect(c.uploads, 0);
  });

  test('খালি ফোন বা কম হিসাবের ফোন ক্লাউডের ব্যাকআপ ঢাকে না', () async {
    final c = _Cloud()..cloudRows = 100;
    expect(await svc(_Local(0), c, DateTime.now).runIfDue(), AutoBackupOutcome.empty);
    // ১ ঘণ্টা পেরোলে আবার চেষ্টা করবে, তাই সময় এগিয়ে দিই
    final later = DateTime.now().add(const Duration(hours: 2));
    expect(await svc(_Local(3), c, () => later).runIfDue(), AutoBackupOutcome.staleDevice);
    expect(c.uploads, 0);
    final later2 = later.add(const Duration(hours: 2));
    expect(await svc(_Local(100), c, () => later2).runIfDue(), AutoBackupOutcome.done);
  });

  test('ব্যর্থ হলে চুপচাপ থামে, ১ ঘণ্টা পরে আবার চেষ্টা', () async {
    var t = DateTime(2026, 12, 10, 9);
    final c = _Cloud()..fail = true;
    final s = svc(_Local(5), c, () => t);
    expect(await s.runIfDue(), AutoBackupOutcome.failed);
    t = t.add(const Duration(minutes: 30));
    expect(await s.runIfDue(), AutoBackupOutcome.notDue);
    c.fail = false;
    t = t.add(const Duration(hours: 1));
    expect(await s.runIfDue(), AutoBackupOutcome.done);
  });

  group('নেট ছাড়া এন্ট্রি, নেট এলে ব্যাকআপ', () {
    test('নেট ছাড়া নতুন এন্ট্রি জমলে নেট আসামাত্র (৪ ঘণ্টা না ঠেকে) ব্যাকআপ হয়', () async {
      var t = DateTime(2026, 12, 12, 9);
      final c = _Cloud();
      final l = _Local(5);
      final s = svc(l, c, () => t);
      expect(await s.runIfDue(), AutoBackupOutcome.done);
      expect(c.uploads, 1);

      // ১ ঘণ্টা পর নেট ছাড়া ৩টি নতুন এন্ট্রি
      t = t.add(const Duration(hours: 1));
      l.rows = 8;
      c.netError = const SocketException('no net');
      expect(await s.runIfDue(), AutoBackupOutcome.notDue);
      expect(AutoBackupPrefs.offlineSeen, isTrue);
      expect(c.uploads, 1);

      // নেট এখনো নেই: ২ মিনিটের আগে আবার চেষ্টা নয়
      t = t.add(const Duration(minutes: 1));
      expect(await s.runIfDue(), AutoBackupOutcome.notDue);

      // নেট এলো
      c.netError = null;
      t = t.add(const Duration(minutes: 2));
      expect(await s.runIfDue(), AutoBackupOutcome.done);
      expect(c.uploads, 2);
      expect(AutoBackupPrefs.offlineSeen, isFalse);
      expect(AutoBackupPrefs.rowsAtOk, 8);
    });

    test('নেট থাকলে নতুন এন্ট্রিতেও ৪ ঘণ্টার নিয়মই চলে (বারবার আপলোড নয়)', () async {
      var t = DateTime(2026, 12, 12, 9);
      final c = _Cloud();
      final l = _Local(5);
      final s = svc(l, c, () => t);
      await s.runIfDue();
      t = t.add(const Duration(hours: 1));
      l.rows = 9;
      expect(await s.runIfDue(), AutoBackupOutcome.notDue);
      expect(AutoBackupPrefs.offlineSeen, isFalse);
      expect(c.uploads, 1);
    });

    test('সময় হওয়ার পর নেট না থাকলে ব্যর্থ, নেট এলে ২ মিনিটের মধ্যে ব্যাকআপ (১ ঘণ্টা অপেক্ষা নয়)', () async {
      var t = DateTime(2026, 12, 12, 9);
      final c = _Cloud()..netError = const SocketException('no net');
      final s = svc(_Local(5), c, () => t);
      expect(await s.runIfDue(), AutoBackupOutcome.failed);
      expect(AutoBackupPrefs.offlineSeen, isTrue);
      c.netError = null;
      t = t.add(const Duration(minutes: 3));
      expect(await s.runIfDue(), AutoBackupOutcome.done);
      expect(c.uploads, 1);
    });

    test('নেটের সমস্যা না হলে (সার্ভারের ত্রুটি) ঘন ঘন চেষ্টা করে না', () async {
      var t = DateTime(2026, 12, 12, 9);
      final c = _Cloud()..fail = true;
      final s = svc(_Local(5), c, () => t);
      expect(await s.runIfDue(), AutoBackupOutcome.failed);
      expect(AutoBackupPrefs.offlineSeen, isFalse);
      t = t.add(const Duration(minutes: 10));
      expect(await s.runIfDue(), AutoBackupOutcome.notDue);
    });

    test('অটো ব্যাকআপ বন্ধ থাকলে নেট এলেও নেয় না', () async {
      AutoBackupPrefs.enabled = false;
      final c = _Cloud();
      expect(await svc(_Local(5), c, DateTime.now).runIfDue(), AutoBackupOutcome.off);
      expect(c.uploads, 0);
    });
  });

  test('লেনদেনের SMS-এর লেখা', () {
    final sale = saleSms(
        name: 'করিম', business: 'রহিম স্টোর', totalPaisa: 50000, paidPaisa: 20000, balanceAfterPaisa: 30000);
    expect(sale, contains('করিম'));
    expect(sale, contains('রহিম স্টোর'));
    expect(sale, contains('বাকি'));
    final paid = paymentSms(
        name: 'করিম', business: 'রহিম স্টোর', amountPaisa: 10000, balanceAfterPaisa: 0);
    expect(paid, contains('আর কিছু বাকি নেই'));
    expect(SmsPrefs.enabled, true);
    SmsPrefs.enabled = false;
    expect(SmsPrefs.enabled, false);
  });
}
