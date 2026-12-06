class Announcement {
  const Announcement({required this.id, required this.title, this.body});
  final String id;
  final String title;
  final String? body;
}

abstract interface class AnnouncementRepository {
  /// সর্বশেষ চালু নোটিশ; না থাকলে null।
  Future<Announcement?> fetchLatest();
}
