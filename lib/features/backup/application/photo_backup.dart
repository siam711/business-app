import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/backup.dart';

String _baseName(String path) => path.split(RegExp(r'[\\/]')).last;

/// কাস্টমারের ছবি ক্লাউডে জমা রাখে ও নতুন ফোনে ফিরিয়ে আনে।
/// ছবির সমস্যায় মূল হিসাবের ব্যাকআপ আটকায় না; ছবি পরের বার আবার চেষ্টা হয়।
class PhotoBackup {
  PhotoBackup(this._db, this._cloud, this._photoDir);
  final AppDatabase _db;
  final PhotoCloudRepository _cloud;
  final Future<Directory> Function() _photoDir;

  Future<List<PartyRow>> _withPhotos() => (_db.select(_db.parties)
        ..where((p) => p.photoPath.isNotNull()))
      .get();

  /// ক্লাউডে এখনো নেই এমন ছবিগুলো পাঠায়; কয়টি পাঠাল তা দেয়।
  Future<int> upload() async {
    final rows = await _withPhotos();
    if (rows.isEmpty) return 0;
    final have = await _cloud.uploadedNames();
    var n = 0;
    for (final r in rows) {
      final name = _baseName(r.photoPath!);
      if (have.contains(name)) continue;
      final f = File(r.photoPath!);
      if (!await f.exists()) continue;
      final bytes = await f.readAsBytes();
      if (bytes.length > 1000000) continue; // সার্ভারের সীমা পেরোলে বাদ
      await _cloud.upload(name, base64.encode(bytes));
      have.add(name);
      n++;
    }
    return n;
  }

  /// ফোনে ছবির ফাইল না থাকলে ক্লাউড থেকে এনে বসায়, ছবির পথ নতুন ফোনের মতো করে।
  Future<int> restore() async {
    final rows = await _withPhotos();
    if (rows.isEmpty) return 0;
    final dir = await _photoDir();
    await dir.create(recursive: true);
    var n = 0;
    for (final r in rows) {
      final name = _baseName(r.photoPath!);
      final dest = '${dir.path}/$name';
      if (!await File(dest).exists()) {
        final data = await _cloud.download(name);
        if (data == null) continue;
        await File(dest).writeAsBytes(base64.decode(data));
        n++;
      }
      if (r.photoPath != dest) {
        await (_db.update(_db.parties)..where((p) => p.id.equals(r.id)))
            .write(PartiesCompanion(photoPath: Value(dest)));
      }
    }
    return n;
  }
}
