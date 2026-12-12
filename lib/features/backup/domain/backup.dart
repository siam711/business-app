/// ক্লাউডে জমা থাকা সর্বশেষ ব্যাকআপের পরিচয় (ভেতরের তথ্য ছাড়া)।
class BackupInfo {
  const BackupInfo({
    required this.createdAt,
    required this.sizeBytes,
    required this.rowCount,
    required this.schemaVersion,
    this.id,
  });

  /// ক্লাউডে এই সংস্করণের পরিচয় (আগের সংস্করণ বাছতে)।
  final String? id;
  final DateTime createdAt;
  final int sizeBytes;
  final int rowCount;
  final int schemaVersion;
}

/// ফোনের ডেটাবেজ থেকে বানানো সংকুচিত ছবি।
class BackupPayload {
  const BackupPayload({
    required this.data,
    required this.rowCount,
    required this.schemaVersion,
  });

  /// gzip + base64 করা JSON লেখা।
  final String data;

  /// হিসাবের সারির সংখ্যা (সেটিংস বাদে)।
  final int rowCount;
  final int schemaVersion;
  int get sizeBytes => data.length;
}

abstract class CloudBackupRepository {
  /// সর্বশেষ ব্যাকআপ (না থাকলে null)।
  Future<BackupInfo?> fetchInfo();

  /// ক্লাউডে থাকা সব সংস্করণ (সর্বোচ্চ ৩টি), নতুনটা আগে।
  Future<List<BackupInfo>> list();

  /// নতুন সংস্করণ যোগ করে; ৩টির বেশি হলে সবচেয়ে পুরোনোটি সার্ভার নিজে মুছে ফেলে।
  Future<void> upload(BackupPayload payload);

  /// [id] না দিলে সর্বশেষটি।
  Future<String?> download({String? id});
}

/// কাস্টমারের ছবির ক্লাউড কপি।
abstract class PhotoCloudRepository {
  Future<Set<String>> uploadedNames();
  Future<void> upload(String name, String base64Data);
  Future<String?> download(String name);
}

abstract class LocalDataSnapshot {
  Future<BackupPayload> export();

  /// ফোনের সব হিসাব মুছে ব্যাকআপের হিসাব বসায়; সফল হলে সারির সংখ্যা দেয়।
  /// ব্যর্থ হলে ফোনের আগের ডেটা অক্ষত থাকে।
  Future<int> restore(String data);

  /// ফোনে এখন কতটি হিসাবের সারি আছে।
  Future<int> countRows();
}
