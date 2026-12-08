class AppBanner {
  const AppBanner({
    required this.id,
    required this.imageUrl,
    this.title,
    this.linkUrl,
  });
  final String id;
  final String imageUrl;
  final String? title;
  final String? linkUrl;
}

abstract interface class BannerRepository {
  /// চালু ব্যানার, অ্যাডমিনের ঠিক করা ক্রমে।
  Future<List<AppBanner>> fetchActive();
}
