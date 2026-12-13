import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'amol_data.dart';

abstract class AmolRepository {
  /// সবার জন্য চালু আমল।
  Future<List<Amol>> fetchActive();

  /// অ্যাডমিনের জন্য সব আমল (বন্ধগুলোসহ)।
  Future<List<Amol>> adminList();

  /// id না থাকলে নতুন, থাকলে বদল।
  Future<void> save(Amol a);
  Future<void> setActive(String id, bool active);

  /// [date] (yyyy-MM-dd) এই দিনে হোমে দেখাবে; null হলে তারিখ সরে যায়।
  Future<void> setDate(String id, String? date);
  Future<void> delete(String id);
}

class SupabaseAmolRepository implements AmolRepository {
  SupabaseAmolRepository(this._c);
  final SupabaseClient _c;

  static const _cols =
      'id, section, title, arabic, bangla, meaning, source, when_text, active, show_on';

  @override
  Future<List<Amol>> fetchActive() async {
    final rows = await _c.from('amols').select(_cols).order('created_at') as List;
    return [for (final r in rows) Amol.fromJson(Map<String, dynamic>.from(r as Map))];
  }

  @override
  Future<List<Amol>> adminList() async {
    final rows = await _c.rpc('admin_amols') as List;
    return [for (final r in rows) Amol.fromJson(Map<String, dynamic>.from(r as Map))];
  }

  @override
  Future<void> save(Amol a) async {
    await _c.rpc('admin_save_amol', params: {
      'p_id': a.id,
      'p_section': a.section,
      'p_title': a.title,
      'p_arabic': a.arabic,
      'p_bangla': a.bangla,
      'p_meaning': a.meaning,
      'p_source': a.source,
      'p_when': a.when,
    });
  }

  @override
  Future<void> setActive(String id, bool active) async =>
      _c.rpc('admin_set_amol_active', params: {'p_id': id, 'p_active': active});

  @override
  Future<void> setDate(String id, String? date) async =>
      _c.rpc('admin_set_amol_date', params: {'p_id': id, 'p_date': date});

  @override
  Future<void> delete(String id) async =>
      _c.rpc('admin_delete_amol', params: {'p_id': id});
}

final amolRepositoryProvider = Provider<AmolRepository>(
    (ref) => SupabaseAmolRepository(Supabase.instance.client));
