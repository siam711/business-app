class Announcement {
  const Announcement(
      {required this.id, required this.title, this.body, this.createdAt});
  final String id;
  final String title;
  final String? body;
  final DateTime? createdAt;
}

abstract interface class AnnouncementRepository {
  /// সর্বশেষ চালু নোটিশ; না থাকলে null।
  Future<Announcement?> fetchLatest();

  /// সব চালু নোটিশ, নতুন আগে।
  Future<List<Announcement>> fetchAll();
}

/// কোন সময় পর্যন্ত নোটিশ দেখা হয়েছে তা ফোনে রাখে।
abstract interface class NoticeSeenStore {
  Future<DateTime?> load();
  Future<void> save(DateTime at);
}
