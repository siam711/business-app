import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../subscription/application/gold_gate.dart';
import '../../../core/money/money_format.dart';
import '../../../core/share/document_preview_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../business/application/business_providers.dart';
import '../application/reports_providers.dart';
import '../domain/report.dart';
import 'period_report_view.dart';
import 'report_document.dart';

class _Picker extends StatelessWidget {
  const _Picker(
      {required this.label, required this.onPrev, required this.onNext});
  final String label;
  final VoidCallback onPrev;
  final VoidCallback? onNext; // null = সামনে যাওয়া যাবে না

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
              tooltip: 'আগের',
              onPressed: onPrev,
              icon: const Icon(Icons.chevron_left)),
          Text(label,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          IconButton(
              tooltip: 'পরের',
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right)),
        ],
      );
}

Future<void> _openPreview(BuildContext context, WidgetRef ref,
    {required String title,
    required String rowsHeader,
    required ReportTotals totals,
    required List<ReportRowData> rows,
    required String fileBase}) async {
  if (!await goldOpen(context, ref, GoldFeature.download)) return;
  if (!context.mounted) return;
  final name = ref.read(myBusinessProvider).valueOrNull?.name ?? 'আমার ব্যবসা';
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => DocumentPreviewScreen(
      title: title,
      docWidth: ReportDocument.width,
      fileBase: fileBase,
      allowPdf: true,
      document: ReportDocument(
        businessName: name,
        title: title,
        rowsHeader: rowsHeader,
        totals: totals,
        rows: rows,
      ),
    ),
  ));
}

class MonthReportView extends ConsumerStatefulWidget {
  const MonthReportView({super.key});

  @override
  ConsumerState<MonthReportView> createState() => _MonthReportViewState();
}

class _MonthReportViewState extends ConsumerState<MonthReportView> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  bool get _isCurrent {
    final n = DateTime.now();
    return _month.year == n.year && _month.month == n.month;
  }

  String get _label =>
      '${banglaMonths[_month.month - 1]} ${toBanglaDigits('${_month.year}')}';

  @override
  Widget build(BuildContext context) {
    ref.watch(myBusinessProvider); // নথিতে ব্যবসার নাম আগে থেকে লোড রাখতে
    final async = ref.watch(monthReportProvider(_month));
    return Column(
      children: [
        _Picker(
          label: _label,
          onPrev: () =>
              setState(() => _month = DateTime(_month.year, _month.month - 1)),
          onNext: _isCurrent
              ? null
              : () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1)),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('রিপোর্ট লোড করা যায়নি')),
            data: (days) {
              final totals = ReportTotals(days);
              final rows = [
                for (final d in days)
                  ReportRowData(dayLabel(d.day), ReportTotals([d]))
              ];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ReportTotalsGrid(totals: totals),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _openPreview(context, ref,
                        title: 'মাসিক রিপোর্ট · $_label',
                        rowsHeader: 'তারিখ',
                        totals: totals,
                        rows: rows,
                        fileBase:
                            'khatazo-report-${_month.year}-${_month.month.toString().padLeft(2, '0')}'),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF / ছবি করুন'),
                  ),
                  const SizedBox(height: 16),
                  for (final r in rows.reversed.where((r) =>
                      r.totals.sales != 0 ||
                      r.totals.expenses != 0 ||
                      r.totals.purchases != 0))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.label),
                      subtitle:
                          Text('লাভ ${formatTaka(r.totals.netProfit)}'),
                      trailing: Text(formatTaka(r.totals.sales),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  if (totals.sales == 0 && totals.expenses == 0)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('এই মাসে কোনো লেনদেন নেই',
                            style: TextStyle(color: AppColors.secondaryText)),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class YearReportView extends ConsumerStatefulWidget {
  const YearReportView({super.key});

  @override
  ConsumerState<YearReportView> createState() => _YearReportViewState();
}

class _YearReportViewState extends ConsumerState<YearReportView> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    ref.watch(myBusinessProvider);
    final async = ref.watch(yearReportProvider(_year));
    return Column(
      children: [
        _Picker(
          label: toBanglaDigits('$_year'),
          onPrev: () => setState(() => _year--),
          onNext: _year >= DateTime.now().year ? null : () => setState(() => _year++),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('রিপোর্ট লোড করা যায়নি')),
            data: (days) {
              final totals = ReportTotals(days);
              final rows = [
                for (var m = 1; m <= 12; m++)
                  ReportRowData(
                    banglaMonths[m - 1],
                    ReportTotals(
                        [for (final d in days) if (d.day.month == m) d]),
                  )
              ];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ReportTotalsGrid(totals: totals),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _openPreview(context, ref,
                        title: 'বার্ষিক রিপোর্ট · ${toBanglaDigits('$_year')}',
                        rowsHeader: 'মাস',
                        totals: totals,
                        rows: rows,
                        fileBase: 'khatazo-report-$_year'),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF / ছবি করুন'),
                  ),
                  const SizedBox(height: 16),
                  for (final r in rows.where((r) =>
                      r.totals.sales != 0 ||
                      r.totals.expenses != 0 ||
                      r.totals.purchases != 0))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.label),
                      subtitle: Text('লাভ ${formatTaka(r.totals.netProfit)}'),
                      trailing: Text(formatTaka(r.totals.sales),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  if (totals.sales == 0 && totals.expenses == 0)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('এই বছরে কোনো লেনদেন নেই',
                            style: TextStyle(color: AppColors.secondaryText)),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
