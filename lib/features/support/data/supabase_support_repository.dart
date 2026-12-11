import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/support_request.dart';

class SupabaseSupportRepository implements SupportRepository {
  SupabaseSupportRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<void> send(String message) =>
      _client.from('support_requests').insert({'message': message.trim()});

  @override
  Future<List<SupportRequest>> fetchMine() async {
    final rows = await _client
        .from('support_requests')
        .select('id,message,reply,replied_at,created_at')
        .order('created_at', ascending: false)
        .limit(50);
    return [
      for (final r in rows)
        SupportRequest(
          id: r['id'] as String,
          message: r['message'] as String,
          createdAt: DateTime.parse('${r['created_at']}').toLocal(),
          reply: r['reply'] as String?,
          repliedAt: r['replied_at'] == null
              ? null
              : DateTime.parse('${r['replied_at']}').toLocal(),
        ),
    ];
  }

  @override
  Future<String> helplineNumber() async {
    final row = await _client
        .from('app_settings')
        .select('value')
        .eq('key', 'support_phone')
        .maybeSingle();
    return '${row?['value'] ?? ''}'.trim();
  }
}
