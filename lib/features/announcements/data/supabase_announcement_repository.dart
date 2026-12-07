import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/announcement.dart';

class SupabaseAnnouncementRepository implements AnnouncementRepository {
  SupabaseAnnouncementRepository(this._client);
  final SupabaseClient _client;

  Announcement _map(Map<String, dynamic> r) => Announcement(
        id: r['id'] as String,
        title: r['title'] as String,
        body: r['body'] as String?,
        createdAt: DateTime.tryParse('${r['created_at']}')?.toLocal(),
      );

  @override
  Future<Announcement?> fetchLatest() async {
    final all = await _fetch(1);
    return all.isEmpty ? null : all.first;
  }

  @override
  Future<List<Announcement>> fetchAll() => _fetch(50);

  Future<List<Announcement>> _fetch(int limit) async {
    final rows = await _client
        .from('announcements')
        .select('id,title,body,created_at')
        .order('created_at', ascending: false)
        .limit(limit);
    return [for (final r in rows) _map(r)];
  }
}
