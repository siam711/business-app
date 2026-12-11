class SupportRequest {
  const SupportRequest({
    required this.id,
    required this.message,
    required this.createdAt,
    this.reply,
    this.repliedAt,
  });
  final String id;
  final String message;
  final DateTime createdAt;
  final String? reply;
  final DateTime? repliedAt;
}

abstract interface class SupportRepository {
  /// বার্তা পাঠায়। ব্যর্থ হলে ব্যতিক্রম ছোড়ে।
  Future<void> send(String message);

  /// নিজের পাঠানো বার্তা ও পাওয়া উত্তর, নতুন আগে।
  Future<List<SupportRequest>> fetchMine();

  /// হেল্পলাইনের ফোন নম্বর; না দেওয়া থাকলে ফাঁকা লেখা।
  Future<String> helplineNumber();
}
