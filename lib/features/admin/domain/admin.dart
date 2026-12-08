class AdminOverview {
  const AdminOverview({
    required this.users,
    required this.businesses,
    required this.backups,
    required this.openSupport,
  });
  final int users;
  final int businesses;
  final int backups;
  final int openSupport;
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.businessName,
    required this.joinedAt,
    required this.lastBackupAt,
  });
  final String id;
  final String? fullName;
  final String? phone;
  final String? email;
  final String? businessName;
  final DateTime joinedAt;
  final DateTime? lastBackupAt;
}

class AdminSupportItem {
  const AdminSupportItem({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.message,
    required this.reply,
    required this.createdAt,
  });
  final String id;
  final String? fullName;
  final String? phone;
  final String message;
  final String? reply;
  final DateTime createdAt;
  bool get answered => reply != null;
}

class AdminNotice {
  const AdminNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.active,
    required this.createdAt,
  });
  final String id;
  final String title;
  final String? body;
  final bool active;
  final DateTime createdAt;
}

abstract interface class AdminRepository {
  Future<bool> isAdmin();
  Future<AdminOverview> overview();
  Future<List<AdminUser>> users();
  Future<List<AdminSupportItem>> supportList();
  Future<void> reply(String id, String text);
  Future<List<AdminNotice>> notices();
  Future<void> addNotice(String title, String? body);
  Future<void> setNoticeActive(String id, bool active);
}
