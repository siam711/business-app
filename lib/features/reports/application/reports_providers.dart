import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_reports_repository.dart';
import '../domain/report.dart';
import '../domain/reports_repository.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftReportsRepository(ref.watch(databaseProvider), business.id);
});

/// শেষ [days] দিন (আজ সহ)।
final lastDaysReportProvider =
    StreamProvider.autoDispose.family<List<DayReport>, int>((ref, days) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  return ref.watch(reportsRepositoryProvider).watchDays(
      from: DateTime(today.year, today.month, today.day - (days - 1)),
      to: today);
});

/// চলতি মাসের ১ তারিখ থেকে আজ পর্যন্ত।
final thisMonthReportProvider =
    StreamProvider.autoDispose<List<DayReport>>((ref) {
  final n = DateTime.now();
  return ref.watch(reportsRepositoryProvider).watchDays(
      from: DateTime(n.year, n.month, 1), to: DateTime(n.year, n.month, n.day));
});

/// শেষ ৩০ দিনের পণ্যভিত্তিক বিক্রি।
final productStatsProvider =
    StreamProvider.autoDispose<List<ProductStat>>((ref) {
  final n = DateTime.now();
  return ref.watch(reportsRepositoryProvider).watchProductStats(
      since: DateTime(n.year, n.month, n.day - 29));
});

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// নির্দিষ্ট মাস ([firstOfMonth] = ১ তারিখ); চলতি মাস হলে আজ পর্যন্ত।
final monthReportProvider = StreamProvider.autoDispose
    .family<List<DayReport>, DateTime>((ref, firstOfMonth) {
  final today = _dateOnly(DateTime.now());
  final last = DateTime(firstOfMonth.year, firstOfMonth.month + 1, 0);
  final to = last.isAfter(today) ? today : last;
  if (to.isBefore(firstOfMonth)) return Stream.value(const <DayReport>[]);
  return ref
      .watch(reportsRepositoryProvider)
      .watchDays(from: firstOfMonth, to: to);
});

/// নির্দিষ্ট বছরের ১ জানুয়ারি থেকে ৩১ ডিসেম্বর (চলতি বছর হলে আজ পর্যন্ত)।
final yearReportProvider =
    StreamProvider.autoDispose.family<List<DayReport>, int>((ref, year) {
  final today = _dateOnly(DateTime.now());
  final last = DateTime(year, 12, 31);
  final to = last.isAfter(today) ? today : last;
  final from = DateTime(year, 1, 1);
  if (to.isBefore(from)) return Stream.value(const <DayReport>[]);
  return ref.watch(reportsRepositoryProvider).watchDays(from: from, to: to);
});
