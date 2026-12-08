import 'dart:convert';
import 'dart:io';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/backup.dart';

/// পুরো লোকাল ডেটাবেজকে (সব টেবিল) এক লেখায় রূপ দেয় ও ফেরত বসায়।
/// টেবিলের তালিকা ডেটাবেজ থেকেই নেওয়া হয়, তাই নতুন টেবিল যোগ হলে আলাদা কাজ লাগে না।
class DbSnapshot implements LocalDataSnapshot {
  DbSnapshot(this._db);
  final AppDatabase _db;

  static const _format = 1;
  static const _metaTable = 'app_meta';

  @override
  Future<int> countRows() async {
    var n = 0;
    for (final t in _db.allTables) {
      if (t.actualTableName == _metaTable) continue;
      final r = await _db
          .customSelect('SELECT COUNT(*) AS c FROM "${t.actualTableName}"')
          .getSingle();
      n += r.read<int>('c');
    }
    return n;
  }

  @override
  Future<BackupPayload> export() async {
    final tables = <String, Object?>{};
    var rowCount = 0;
    for (final t in _db.allTables) {
      final name = t.actualTableName;
      final cols = [for (final c in t.$columns) c.name];
      final rows = await _db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = {
        'columns': cols,
        'rows': [
          for (final r in rows) [for (final c in cols) r.data[c]],
        ],
      };
      if (name != _metaTable) rowCount += rows.length;
    }
    final json = jsonEncode({
      'format': _format,
      'schema': _db.schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'tables': tables,
    });
    final data = base64.encode(gzip.encode(utf8.encode(json)));
    return BackupPayload(
        data: data, rowCount: rowCount, schemaVersion: _db.schemaVersion);
  }

  @override
  Future<int> restore(String data) async {
    final Map<String, dynamic> doc;
    try {
      doc = jsonDecode(utf8.decode(gzip.decode(base64.decode(data))))
          as Map<String, dynamic>;
    } catch (_) {
      throw const AppException('ব্যাকআপটি নষ্ট বা পড়া যাচ্ছে না।');
    }
    if (doc['format'] != _format) {
      throw const AppException('ব্যাকআপের ধরন চেনা যাচ্ছে না। অ্যাপ আপডেট করুন।');
    }
    final schema = doc['schema'];
    if (schema is! int || schema > _db.schemaVersion) {
      throw const AppException(
          'এই ব্যাকআপ অ্যাপের নতুন সংস্করণের। আগে অ্যাপ আপডেট করুন।');
    }
    final saved = doc['tables'];
    if (saved is! Map) {
      throw const AppException('ব্যাকআপটি নষ্ট বা পড়া যাচ্ছে না।');
    }

    var restored = 0;
    try {
      await _db.transaction(() async {
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        final tables = _db.allTables.toList();
        for (final t in tables.reversed) {
          await _db.customStatement('DELETE FROM "${t.actualTableName}"');
        }
        for (final t in tables) {
          final name = t.actualTableName;
          final entry = saved[name];
          if (entry is! Map) continue; // পুরোনো ব্যাকআপে এই টেবিল ছিল না
          final savedCols = [for (final c in entry['columns'] as List) '$c'];
          final known = {for (final c in t.$columns) c.name};
          final useIdx = [
            for (var i = 0; i < savedCols.length; i++)
              if (known.contains(savedCols[i])) i
          ];
          if (useIdx.isEmpty) continue;
          final colList = useIdx.map((i) => '"${savedCols[i]}"').join(',');
          final marks = List.filled(useIdx.length, '?').join(',');
          for (final row in entry['rows'] as List) {
            final r = row as List;
            if (r.length != savedCols.length) {
              throw const FormatException('row length');
            }
            await _db.customStatement(
              'INSERT INTO "$name" ($colList) VALUES ($marks)',
              [for (final i in useIdx) r[i]],
            );
            if (name != _metaTable) restored++;
          }
        }
      });
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(
          'পুনরুদ্ধার করা যায়নি। আপনার ফোনের আগের ডেটা অক্ষত আছে।');
    }
    return restored;
  }
}
