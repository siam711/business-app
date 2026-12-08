import 'report.dart';

abstract interface class ReportsRepository {
  /// [from] থেকে [to] পর্যন্ত (দুটোই ধরে) প্রতিদিনের হিসাব; লেনদেন না থাকলেও প্রতিদিনের সারি থাকে।
  Stream<List<DayReport>> watchDays({
    required DateTime from,
    required DateTime to,
  });

  /// [since] থেকে এখন পর্যন্ত প্রতিটি চালু পণ্যের বিক্রি ও স্টক।
  Stream<List<ProductStat>> watchProductStats({required DateTime since});
}
