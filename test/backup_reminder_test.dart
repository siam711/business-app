import 'dart:io';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/backup/application/auto_backup.dart';
import 'package:business_app/features/backup/presentation/backup_reminder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('rem');
    LocalCache.init(dir);
  });
  tearDown(() {
    LocalCache.reset();
    dir.deleteSync(recursive: true);
  });

  test('৭ দিনের কম হলে মনে করানো নেই, বেশি হলে দিন গোনে', () {
    final t = DateTime(2026, 12, 20);
    expect(AutoBackupPrefs.staleDays(t), isNull);
    AutoBackupPrefs.firstSeen = DateTime(2026, 12, 15);
    expect(AutoBackupPrefs.staleDays(t), isNull);
    AutoBackupPrefs.firstSeen = DateTime(2026, 12, 10);
    expect(AutoBackupPrefs.staleDays(t), 10);
    AutoBackupPrefs.lastOk = DateTime(2026, 12, 19);
    expect(AutoBackupPrefs.staleDays(t), isNull);
  });

  testWidgets('কার্ড শুধু ৭ দিন পরে দেখায়', (t) async {
    AutoBackupPrefs.firstSeen = DateTime(2026, 12, 1);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: BackupReminderCard(now: () => DateTime(2026, 12, 5)))));
    expect(find.byKey(const Key('backupReminder')), findsNothing);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: BackupReminderCard(now: () => DateTime(2026, 12, 9)))));
    expect(find.byKey(const Key('backupReminder')), findsOneWidget);
    expect(find.textContaining('দিন ধরে ব্যাকআপ হয়নি'), findsOneWidget);
  });
}
