import 'package:business_app/features/reports/domain/report.dart';
import 'package:business_app/features/reports/domain/reports_repository.dart';

class FakeReportsRepository implements ReportsRepository {
  FakeReportsRepository({this.stats = const []});
  final List<ProductStat> stats;

  @override
  Stream<List<DayReport>> watchDays(
      {required DateTime from, required DateTime to}) {
    final out = <DayReport>[];
    for (var d = DateTime(from.year, from.month, from.day);
        !d.isAfter(to);
        d = DateTime(d.year, d.month, d.day + 1)) {
      final today = d == DateTime(to.year, to.month, to.day);
      out.add(DayReport(
        day: d,
        salesPaisa: today ? 500000 : 0,
        salesCount: today ? 2 : 0,
        grossProfitPaisa: today ? 100000 : 0,
        expensesPaisa: today ? 20000 : 0,
      ));
    }
    return Stream.value(out);
  }

  @override
  Stream<List<ProductStat>> watchProductStats({required DateTime since}) =>
      Stream.value(stats);
}

