import 'dart:typed_data';

class AdminOverview {
  const AdminOverview({
    required this.users,
    required this.businesses,
    required this.backups,
    required this.openSupport,
    this.paid = 0,
    this.pendingPayments = 0,
  });
  final int users;
  final int businesses;
  final int backups;
  final int openSupport;
  final int paid;
  final int pendingPayments;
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
    this.subscriptionExpiresAt,
  });
  final String id;
  final String? fullName;
  final String? phone;
  final String? email;
  final String? businessName;
  final DateTime joinedAt;
  final DateTime? lastBackupAt;
  final DateTime? subscriptionExpiresAt;

  bool get subscribed =>
      subscriptionExpiresAt != null && subscriptionExpiresAt!.isAfter(DateTime.now());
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

class AdminBanner {
  const AdminBanner({
    required this.id,
    required this.imageUrl,
    required this.title,
    required this.linkUrl,
    required this.active,
  });
  final String id;
  final String imageUrl;
  final String? title;
  final String? linkUrl;
  final bool active;
}

/// নোটিফিকেশন পাঠানোর ফল। [pushFailed] সত্য হলে ইনবক্সে গেছে কিন্তু ফোনে পাঠানো যায়নি।
class PushResult {
  const PushResult({this.sent = 0, this.failed = 0, this.devices = 0, this.pushed = false, this.pushFailed = false});
  final int sent, failed, devices;
  final bool pushed, pushFailed;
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

  /// ইনবক্সে বার্তা রাখে; [push] সত্য হলে ফোনেও পাঠায়। [userId] না দিলে সব গ্রাহককে।
  Future<PushResult> sendNotification(
      {String? userId, required String title, String? body, required bool push});
  Future<List<AdminBanner>> banners();
  Future<void> addBanner(Uint8List bytes, {String? title, String? link});
  Future<void> setBannerActive(String id, bool active);
  Future<void> deleteBanner(String id);
  Future<void> moveBanner(String id, {required bool up});
}
