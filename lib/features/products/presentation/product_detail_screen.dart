import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../subscription/application/gold_gate.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/product_providers.dart';
import '../domain/product.dart';
import 'product_form_screen.dart';
import 'stock_adjust_screen.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productId});
  final String productId;

  Future<void> _archive(BuildContext context, WidgetRef ref, Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নিশ্চিত করুন'),
        content: Text('"${p.name}" পণ্য তালিকা থেকে সরানো হবে। '
            'পুরোনো হিসাব থেকে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('সরান'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(productRepositoryProvider).archive(p.id);
      if (context.mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(productProvider(productId));
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('পণ্য')),
        body: const Center(child: Text('পণ্যটি পাওয়া যায়নি।')),
      );
    }
    final movements = ref.watch(stockMovementsProvider(productId));
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            tooltip: 'তথ্য বদলান',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ProductFormScreen(product: p),
            )),
          ),
          IconButton(
            tooltip: 'তালিকা থেকে সরান',
            icon: const Icon(Icons.archive_outlined),
            onPressed: () => _archive(context, ref, p),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.card,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('বর্তমান স্টক',
                      style: TextStyle(color: AppColors.secondaryText)),
                  const SizedBox(height: 4),
                  Text(
                    '${formatQuantity(p.stockMilli)} ${p.unit.label}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: p.stockMilli <= 0
                          ? AppColors.warning
                          : AppColors.success,
                    ),
                  ),
                  const Divider(height: 24),
                  Text('বিক্রয় মূল্য: ${formatTaka(p.salePricePaisa)}'),
                  const SizedBox(height: 4),
                  Text('ক্রয় মূল্য: ${formatTaka(p.costPricePaisa)}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.tune),
            label: const Text('স্টক সমন্বয়'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.darkOrange,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () async {
              if (!await goldOpen(context, ref, GoldFeature.stock)) return;
              if (!context.mounted) return;
              await Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => StockAdjustScreen(product: p),
              ));
            },
          ),
          const SizedBox(height: 20),
          const Text('স্টকের হিসাব',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          movements.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
            data: (list) => list.isEmpty
                ? const Text('এখনো কোনো লেনদেন নেই।',
                    style: TextStyle(color: AppColors.secondaryText))
                : Column(
                    children: [
                      for (final m in list)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                              '${m.kind.label}${m.reason == null ? '' : ' · ${m.reason}'}'),
                          subtitle: Text(formatDateTimeBn(m.createdAt)),
                          trailing: Text(
                            '${m.deltaMilli > 0 ? '+' : ''}${formatQuantity(m.deltaMilli)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: m.deltaMilli < 0
                                  ? AppColors.warning
                                  : AppColors.success,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
