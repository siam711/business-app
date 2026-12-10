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
  Future<List<Announcement>> fetchAll() => _fetch(50, withMessages: true);

  Future<List<Announcement>> _fetch(int limit, {bool withMessages = false}) async {
    final rows = await _client
        .from('announcements')
        .select('id,title,body,created_at')
        .order('created_at', ascending: false)
        .limit(limit);
    final all = [for (final r in rows) _map(r)];
    if (withMessages) {
      // নির্দিষ্ট গ্রাহকের নামে পাঠানো ব্যক্তিগত বার্তাও ইনবক্সে আসে
      try {
        final msgs = await _client
            .from('user_messages')
            .select('id,title,body,created_at')
            .order('created_at', ascending: false)
            .limit(limit);
        all.addAll([for (final r in msgs) _map(r)]);
      } catch (_) {}
      all.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
    return all.take(limit).toList();
  }
}
