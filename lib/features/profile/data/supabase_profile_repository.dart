import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/profile.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Profile?> fetchMine() async {
    try {
      final row = await _client.from('profiles').select().maybeSingle();
      if (row == null) return null;
      return Profile(
        fullName: row['full_name'] as String,
        phone: row['phone'] as String,
      );
    } catch (_) {
      // প্রোফাইল না পেলেও অ্যাপ চলবে; নাম হাতে লেখা যাবে
      return null;
    }
  }
}
