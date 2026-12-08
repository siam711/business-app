import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/admin.dart';

DateTime _dt(Object? v) => DateTime.parse('$v').toLocal();
DateTime? _dtn(Object? v) => v == null ? null : _dt(v);

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._c);
  final SupabaseClient _c;

  @override
  Future<bool> isAdmin() async => (await _c.rpc('is_admin')) == true;

  @override
  Future<AdminOverview> overview() async {
    final r = await _c.rpc('admin_overview') as Map<String, dynamic>;
    return AdminOverview(
      users: r['users'] as int,
      businesses: r['businesses'] as int,
      backups: r['backups'] as int,
      openSupport: r['open_support'] as int,
    );
  }

  @override
  Future<List<AdminUser>> users() async {
    final rows = await _c.rpc('admin_users') as List;
    return [
      for (final r in rows)
        AdminUser(
          id: r['id'] as String,
          fullName: r['full_name'] as String?,
          phone: r['phone'] as String?,
          email: r['email'] as String?,
          businessName: r['business_name'] as String?,
          joinedAt: _dt(r['joined_at']),
          lastBackupAt: _dtn(r['last_backup_at']),
        ),
    ];
  }

  @override
  Future<List<AdminSupportItem>> supportList() async {
    final rows = await _c.rpc('admin_support_list') as List;
    return [
      for (final r in rows)
        AdminSupportItem(
          id: r['id'] as String,
          fullName: r['full_name'] as String?,
          phone: r['phone'] as String?,
          message: r['message'] as String,
          reply: r['reply'] as String?,
          createdAt: _dt(r['created_at']),
        ),
    ];
  }

  @override
  Future<void> reply(String id, String text) =>
      _c.rpc('admin_reply_support', params: {'p_id': id, 'p_reply': text});

  @override
  Future<List<AdminNotice>> notices() async {
    final rows = await _c.rpc('admin_announcements') as List;
    return [
      for (final r in rows)
        AdminNotice(
          id: r['id'] as String,
          title: r['title'] as String,
          body: r['body'] as String?,
          active: r['active'] as bool,
          createdAt: _dt(r['created_at']),
        ),
    ];
  }

  @override
  Future<void> addNotice(String title, String? body) => _c.rpc(
      'admin_add_announcement', params: {'p_title': title, 'p_body': body});

  @override
  Future<void> setNoticeActive(String id, bool active) => _c.rpc(
      'admin_set_announcement_active',
      params: {'p_id': id, 'p_active': active});
}
