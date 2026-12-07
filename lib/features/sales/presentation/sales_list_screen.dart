import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/sales_providers.dart';
import '../domain/sale.dart';
import 'sale_detail_screen.dart';

class SalesListScreen extends ConsumerWidget {
  const SalesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(recentSalesProvider(null));
    return Scaffold(
      appBar: AppBar(title: const Text('বিক্রির তালিকা')),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (sales) => sales.isEmpty
            ? const Center(
                child: Text('এখনো কোনো বিক্রি নেই।',
                    style: TextStyle(color: AppColors.secondaryText)))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [for (final s in sales) SaleTile(sale: s)],
              ),
      ),
    );
  }
}

class SaleTile extends StatelessWidget {
  const SaleTile({super.key, required this.sale});
  final Sale sale;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.card,
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(
              sale.isCancelled ? Icons.cancel_outlined : Icons.sell_outlined,
              color: sale.isCancelled ? AppColors.warning : AppColors.success),
          title: Text(sale.partyName ?? 'নগদ ক্রেতা'),
          subtitle: Text([
            formatDateTimeBn(sale.createdAt),
            if (sale.isCancelled) 'বাতিল',
            if (!sale.isCancelled && sale.duePaisa > 0)
              'বাকি ${formatTaka(sale.duePaisa)}',
          ].join(' · ')),
          trailing: Text(
            formatTaka(sale.totalPaisa),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: sale.isCancelled ? TextDecoration.lineThrough : null,
            ),
          ),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SaleDetailScreen(saleId: sale.id))),
        ),
      );
}
