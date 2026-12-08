import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../application/reports_providers.dart';
import '../domain/report.dart';

/// শেষ ৩০ দিনের জনপ্রিয় বা কম বিক্রির পণ্য।
class ProductRankingScreen extends ConsumerWidget {
  const ProductRankingScreen({super.key, required this.popular});
  final bool popular;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productStatsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(popular ? 'জনপ্রিয় পণ্য' : 'কম বিক্রি পণ্য')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('লোড করা যায়নি')),
        data: (all) {
          final list = popular ? popularProducts(all) : slowProducts(all);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                popular
                    ? 'শেষ ৩০ দিনে বিক্রির টাকা অনুযায়ী সেরা পণ্য।'
                    : 'স্টকে আছে অথচ শেষ ৩০ দিনে সবচেয়ে কম বিক্রি হয়েছে।',
                style: const TextStyle(color: AppColors.secondaryText),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      popular
                          ? 'শেষ ৩০ দিনে কোনো বিক্রি নেই'
                          : 'স্টকে থাকা কোনো পণ্য নেই',
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                  ),
                )
              else
                for (var i = 0; i < list.length; i++)
                  Card(
                    color: AppColors.card,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primarySoft,
                        foregroundColor: AppColors.primary,
                        child: Text(toBanglaDigits('${i + 1}')),
                      ),
                      title: Text(list[i].name),
                      subtitle: Text(
                          'বিক্রি ${formatQuantity(list[i].soldQtyMilli)} ${list[i].unit.label} · স্টক ${formatQuantity(list[i].stockMilli)}'),
                      trailing: Text(formatTaka(list[i].soldPaisa),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
