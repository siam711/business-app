import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../reports/application/reports_providers.dart';
import '../../reports/domain/report.dart';
import '../application/plan_providers.dart';
import '../domain/plan.dart';

/// চলতি মাসের বিক্রি ও লাভের লক্ষ্য এবং এখন পর্যন্ত কতটা হলো।
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    final month = ref.watch(thisMonthReportProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবসার পরিকল্পনা')),
      body: plan.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('লোড করা যায়নি')),
        data: (p) {
          final t = ReportTotals(month.valueOrNull ?? const []);
          final now = DateTime.now();
          final lastDay = DateTime(now.year, now.month + 1, 0).day;
          final left = lastDay - now.day + 1;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${toBanglaDigits('${now.month}')} মাসের লক্ষ্য',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('মাস শেষ হতে আজ সহ ${toBanglaDigits('$left')} দিন বাকি',
                  style: const TextStyle(color: AppColors.secondaryText)),
              const SizedBox(height: 16),
              _Goal(
                  title: 'বিক্রির লক্ষ্য',
                  target: p.salesTargetPaisa,
                  achieved: t.sales,
                  left: left),
              const SizedBox(height: 12),
              _Goal(
                  title: 'লাভের লক্ষ্য',
                  target: p.profitTargetPaisa,
                  achieved: t.netProfit,
                  left: left),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => _edit(context, ref, p),
                child: Text(p.salesTargetPaisa == null &&
                        p.profitTargetPaisa == null
                    ? 'লক্ষ্য ঠিক করুন'
                    : 'লক্ষ্য বদলান'),
              ),
              const SizedBox(height: 8),
              const Text(
                  'লক্ষ্য প্রতি মাসে একই থাকে; চাইলে যেকোনো সময় বদলাতে পারবেন।',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
            ],
          );
        },
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Plan p) async {
    final s = TextEditingController(
        text: p.salesTargetPaisa == null ? '' : '${p.salesTargetPaisa! ~/ 100}');
    final l = TextEditingController(
        text: p.profitTargetPaisa == null ? '' : '${p.profitTargetPaisa! ~/ 100}');
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('মাসিক লক্ষ্য (টাকা)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: s,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'বিক্রির লক্ষ্য'),
              ),
              TextField(
                controller: l,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'লাভের লক্ষ্য'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!,
                      style: const TextStyle(color: AppColors.warning)),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () async {
                int? parse(String v) =>
                    v.trim().isEmpty ? null : parseTakaToPaisa(v);
                final sp = parse(s.text);
                final lp = parse(l.text);
                if ((s.text.trim().isNotEmpty && (sp == null || sp <= 0)) ||
                    (l.text.trim().isNotEmpty && (lp == null || lp <= 0))) {
                  setS(() => error = 'সঠিক অঙ্ক লিখুন (শূন্যের বেশি)');
                  return;
                }
                await ref
                    .read(planRepositoryProvider)
                    .save(Plan(salesTargetPaisa: sp, profitTargetPaisa: lp));
                ref.invalidate(planProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );
    s.dispose();
    l.dispose();
  }
}

class _Goal extends StatelessWidget {
  const _Goal(
      {required this.title,
      required this.target,
      required this.achieved,
      required this.left});
  final String title;
  final int? target;
  final int achieved;
  final int left;

  @override
  Widget build(BuildContext context) {
    final t = target;
    return Card(
      color: AppColors.card,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (t == null)
              const Text('লক্ষ্য ঠিক করা নেই',
                  style: TextStyle(color: AppColors.secondaryText))
            else ...[
              Text('${formatTaka(achieved)} / ${formatTaka(t)}'),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (achieved / t).clamp(0.0, 1.0),
                minHeight: 8,
                color: AppColors.primary,
                backgroundColor: AppColors.primarySoft,
              ),
              const SizedBox(height: 8),
              Text(
                achieved >= t
                    ? 'লক্ষ্য পূরণ হয়েছে 🎉'
                    : 'বাকি ${formatTaka(t - achieved)}; প্রতিদিন গড়ে ${formatTaka(perDayNeeded(targetPaisa: t, achievedPaisa: achieved, daysLeftIncludingToday: left))} দরকার',
                style: const TextStyle(color: AppColors.secondaryText),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
