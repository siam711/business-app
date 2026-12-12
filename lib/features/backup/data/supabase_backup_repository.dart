import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/backup.dart';

BackupInfo _info(Map<String, dynamic> row) => BackupInfo(
      id: row['id'] as String?,
      createdAt: DateTime.parse('${row['created_at']}').toLocal(),
      sizeBytes: row['size_bytes'] as int,
      rowCount: row['row_count'] as int,
      schemaVersion: row['schema_version'] as int,
    );

class SupabaseBackupRepository implements CloudBackupRepository {
  SupabaseBackupRepository(this._client);
  final SupabaseClient _client;

  static const _cols = 'id,created_at,size_bytes,row_count,schema_version';

  @override
  Future<List<BackupInfo>> list() async {
    final rows = await _client
        .from('cloud_backups')
        .select(_cols)
        .order('created_at', ascending: false)
        .limit(3);
    return [for (final r in rows) _info(r)];
  }

  @override
  Future<BackupInfo?> fetchInfo() async {
    final all = await list();
    return all.isEmpty ? null : all.first;
  }

  @override
  Future<void> upload(BackupPayload p) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('লগইন নেই');
    await _client.from('cloud_backups').insert({
      'user_id': uid,
      'payload': p.data,
      'row_count': p.rowCount,
      'schema_version': p.schemaVersion,
      'size_bytes': p.sizeBytes,
    });
  }

  @override
  Future<String?> download({String? id}) async {
    final q = _client.from('cloud_backups').select('payload');
    final row = id != null
        ? await q.eq('id', id).maybeSingle()
        : await q.order('created_at', ascending: false).limit(1).maybeSingle();
    return row?['payload'] as String?;
  }
}

class SupabasePhotoRepository implements PhotoCloudRepository {
  SupabasePhotoRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Set<String>> uploadedNames() async {
    final rows = await _client.from('cloud_photos').select('name');
    return {for (final r in rows) r['name'] as String};
  }

  @override
  Future<void> upload(String name, String base64Data) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('লগইন নেই');
    await _client.from('cloud_photos').upsert(
        {'user_id': uid, 'name': name, 'data': base64Data},
        onConflict: 'user_id,name', ignoreDuplicates: true);
  }

  @override
  Future<String?> download(String name) async {
    final row = await _client
        .from('cloud_photos')
        .select('data')
        .eq('name', name)
        .maybeSingle();
    return row?['data'] as String?;
  }
}
