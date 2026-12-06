import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/announcement.dart';

class SupabaseAnnouncementRepository implements AnnouncementRepository {
  SupabaseAnnouncementRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Announcement?> fetchLatest() async {
    final rows = await _client
        .from('announcements')
        .select('id,title,body')
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return Announcement(
      id: r['id'] as String,
      title: r['title'] as String,
      body: r['body'] as String?,
    );
  }
}
