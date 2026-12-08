import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../application/reports_providers.dart';
import '../domain/report.dart';

const _weekdays = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহ', 'শুক্র', 'শনি', 'রবি'];

String dayLabel(DateTime d) =>
    toBanglaDigits('${d.day}/${d.month}');

/// আজ (days = 1) বা শেষ ৭ দিনের (days = 7) সারাংশ।
class PeriodReportView extends ConsumerWidget {
  const PeriodReportView({super.key, required this.days});
  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(lastDaysReportProvider(days));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) =>
          const Center(child: Text('রিপোর্ট লোড করা যায়নি')),
      data: (list) {
        final t = ReportTotals(list);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ReportTotalsGrid(totals: t),
            if (days > 1) ...[
              const SizedBox(height: 20),
              const Text('দিনভিত্তিক বিক্রি',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _Bars(list: list),
              const SizedBox(height: 12),
              for (final d in list.reversed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                      '${_weekdays[d.day.weekday - 1]}, ${dayLabel(d.day)}'),
                  subtitle: Text(
                      'লাভ ${formatTaka(d.netProfitPaisa)} · ${toBanglaDigits('${d.salesCount}')}টি বিক্রি'),
                  trailing: Text(formatTaka(d.salesPaisa),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
            const SizedBox(height: 8),
            const Text(
              'লাভ = বিক্রয়মূল্য − কেনা-দাম − খরচ। বাকিতে বিক্রিও বিক্রির মোটে ধরা হয়, '
              'কিন্তু নগদে নয়।',
              style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
            ),
          ],
        );
      },
    );
  }
}

class ReportTotalsGrid extends StatelessWidget {
  const ReportTotalsGrid({required this.totals});
  final ReportTotals totals;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, int v, {Color? color}) => Expanded(
          child: Card(
            color: AppColors.card,
            margin: const EdgeInsets.all(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(formatTaka(v),
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: color)),
                  ),
                  const SizedBox(height: 4),
                  Text(label, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ),
        );
    return Column(
      children: [
        Row(children: [
          cell('বিক্রি', totals.sales),
          cell('লাভ', totals.netProfit,
              color: totals.netProfit < 0
                  ? AppColors.warning
                  : AppColors.success),
        ]),
        Row(children: [
          cell('কেনা', totals.purchases),
          cell('খরচ', totals.expenses),
          cell('টাকা জমা', totals.deposits),
        ]),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.list});
  final List<DayReport> list;

  @override
  Widget build(BuildContext context) {
    final max = list.fold<int>(0, (m, d) => d.salesPaisa > m ? d.salesPaisa : m);
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in list)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor:
                              max == 0 ? 0.02 : (d.salesPaisa / max).clamp(0.02, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_weekdays[d.day.weekday - 1],
                        style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
