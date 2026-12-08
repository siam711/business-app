import '../../../core/errors/app_exception.dart';
import '../domain/backup.dart';

/// ব্যাকআপ নেওয়া ও ফিরিয়ে আনার নিয়ম।
class BackupService {
  BackupService(this._local, this._cloud);
  final LocalDataSnapshot _local;
  final CloudBackupRepository _cloud;

  static const maxBytes = 15 * 1024 * 1024;

  /// সফল হলে ব্যাকআপের সারি সংখ্যা দেয়।
  Future<int> backupNow() async {
    final p = await _local.export();
    if (p.rowCount == 0) {
      // খালি ফোন দিয়ে ব্যাকআপ নিলে আগের ভালো ব্যাকআপ মুছে যেত
      throw const AppException(
          'এই ফোনে এখনো কোনো হিসাব নেই। খালি ব্যাকআপ নেওয়া হয়নি, যাতে আগের ব্যাকআপ নষ্ট না হয়।');
    }
    if (p.sizeBytes > maxBytes) {
      throw const AppException('ডেটা অনেক বড় হয়ে গেছে, ব্যাকআপ নেওয়া যাচ্ছে না। সাপোর্টে জানান।');
    }
    await _cloud.upload(p);
    return p.rowCount;
  }

  /// সফল হলে ফেরানো সারির সংখ্যা দেয়।
  Future<int> restoreLatest() async {
    final data = await _cloud.download();
    if (data == null) {
      throw const AppException('ক্লাউডে কোনো ব্যাকআপ পাওয়া যায়নি।');
    }
    return _local.restore(data);
  }
}
