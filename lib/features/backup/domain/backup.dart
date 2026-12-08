/// ক্লাউডে জমা থাকা সর্বশেষ ব্যাকআপের পরিচয় (ভেতরের তথ্য ছাড়া)।
class BackupInfo {
  const BackupInfo({
    required this.createdAt,
    required this.sizeBytes,
    required this.rowCount,
    required this.schemaVersion,
  });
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
  Future<BackupInfo?> fetchInfo();
  Future<void> upload(BackupPayload payload);
  Future<String?> download();
}

abstract class LocalDataSnapshot {
  Future<BackupPayload> export();

  /// ফোনের সব হিসাব মুছে ব্যাকআপের হিসাব বসায়; সফল হলে সারির সংখ্যা দেয়।
  /// ব্যর্থ হলে ফোনের আগের ডেটা অক্ষত থাকে।
  Future<int> restore(String data);

  /// ফোনে এখন কতটি হিসাবের সারি আছে।
  Future<int> countRows();
}
