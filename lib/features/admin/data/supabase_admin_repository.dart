import 'dart:math';
import 'dart:typed_data';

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
      paid: (r['paid'] as int?) ?? 0,
      pendingPayments: (r['pending_payments'] as int?) ?? 0,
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
          subscriptionExpiresAt: _dtn(r['subscription_expires_at']),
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
  Future<PushResult> sendNotification(
      {String? userId, required String title, String? body, required bool push}) async {
    final t = title.trim();
    final b = (body ?? '').trim();
    if (userId == null) {
      await _c.rpc('admin_add_announcement', params: {'p_title': t, 'p_body': b});
    } else {
      await _c.rpc('admin_send_message',
          params: {'p_user': userId, 'p_title': t, 'p_body': b});
    }
    if (!push) return const PushResult();
    try {
      final res = await _c.functions.invoke('send-push',
          body: {'title': t, 'body': b, if (userId != null) 'user_id': userId});
      final d = res.data;
      if (res.status != 200 || d is! Map) return const PushResult(pushFailed: true);
      return PushResult(
        sent: (d['sent'] as num?)?.toInt() ?? 0,
        failed: (d['failed'] as num?)?.toInt() ?? 0,
        devices: (d['devices'] as num?)?.toInt() ?? 0,
        pushed: true,
      );
    } catch (_) {
      return const PushResult(pushFailed: true);
    }
  }

  @override
  Future<void> setNoticeActive(String id, bool active) => _c.rpc(
      'admin_set_announcement_active',
      params: {'p_id': id, 'p_active': active});

  @override
  Future<List<AdminBanner>> banners() async {
    final rows = await _c.rpc('admin_banners') as List;
    return [
      for (final r in rows)
        AdminBanner(
          id: r['id'] as String,
          imageUrl:
              _c.storage.from('banners').getPublicUrl(r['image_path'] as String),
          title: r['title'] as String?,
          linkUrl: r['link_url'] as String?,
          active: r['active'] as bool,
        ),
    ];
  }

  static (String, String) _typeOf(Uint8List b) {
    if (b.length > 8 && b[0] == 0x89 && b[1] == 0x50) return ('png', 'image/png');
    if (b.length > 12 && b[8] == 0x57 && b[9] == 0x45) return ('webp', 'image/webp');
    return ('jpg', 'image/jpeg');
  }

  @override
  Future<void> addBanner(Uint8List bytes, {String? title, String? link}) async {
    final (ext, mime) = _typeOf(bytes);
    final name =
        '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(9999)}.$ext';
    await _c.storage
        .from('banners')
        .uploadBinary(name, bytes, fileOptions: FileOptions(contentType: mime));
    try {
      await _c.rpc('admin_add_banner',
          params: {'p_path': name, 'p_title': title, 'p_link': link});
    } catch (e) {
      // তালিকায় ঢোকেনি, তাই ছবিটা ফেলে না রেখে মুছি
      try {
        await _c.storage.from('banners').remove([name]);
      } catch (_) {}
      rethrow;
    }
  }

  @override
  Future<void> setBannerActive(String id, bool active) =>
      _c.rpc('admin_set_banner_active', params: {'p_id': id, 'p_active': active});

  @override
  Future<void> deleteBanner(String id) async {
    final path = await _c.rpc('admin_delete_banner', params: {'p_id': id});
    if (path is String && path.isNotEmpty) {
      try {
        await _c.storage.from('banners').remove([path]);
      } catch (_) {}
    }
  }

  @override
  Future<void> moveBanner(String id, {required bool up}) =>
      _c.rpc('admin_move_banner', params: {'p_id': id, 'p_up': up});
}
