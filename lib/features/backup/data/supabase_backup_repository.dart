import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/backup.dart';

class SupabaseBackupRepository implements CloudBackupRepository {
  SupabaseBackupRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<BackupInfo?> fetchInfo() async {
    final row = await _client
        .from('cloud_backups')
        .select('created_at,size_bytes,row_count,schema_version')
        .maybeSingle();
    if (row == null) return null;
    return BackupInfo(
      createdAt: DateTime.parse('${row['created_at']}').toLocal(),
      sizeBytes: row['size_bytes'] as int,
      rowCount: row['row_count'] as int,
      schemaVersion: row['schema_version'] as int,
    );
  }

  @override
  Future<void> upload(BackupPayload p) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('লগইন নেই');
    await _client.from('cloud_backups').upsert({
      'user_id': uid,
      'payload': p.data,
      'row_count': p.rowCount,
      'schema_version': p.schemaVersion,
      'size_bytes': p.sizeBytes,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  @override
  Future<String?> download() async {
    final row =
        await _client.from('cloud_backups').select('payload').maybeSingle();
    return row?['payload'] as String?;
  }
}
