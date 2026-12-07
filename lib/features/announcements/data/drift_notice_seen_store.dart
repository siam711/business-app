import '../../../core/database/app_database.dart';
import '../domain/announcement.dart';

class DriftNoticeSeenStore implements NoticeSeenStore {
  DriftNoticeSeenStore(this._db);
  final AppDatabase _db;
  static const _key = 'notices_seen_at';

  @override
  Future<DateTime?> load() async {
    final v = await _db.getMeta(_key);
    return v == null ? null : DateTime.tryParse(v);
  }

  @override
  Future<void> save(DateTime at) => _db.setMeta(_key, at.toIso8601String());
}
