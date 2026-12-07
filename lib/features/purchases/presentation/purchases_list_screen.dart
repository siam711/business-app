import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/purchases_providers.dart';
import '../domain/purchase.dart';
import 'purchase_detail_screen.dart';

class PurchasesListScreen extends ConsumerWidget {
  const PurchasesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(recentPurchasesProvider(null));
    return Scaffold(
      appBar: AppBar(title: const Text('কেনার তালিকা')),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (sales) => sales.isEmpty
            ? const Center(
                child: Text('এখনো কোনো কেনা নেই।',
                    style: TextStyle(color: AppColors.secondaryText)))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [for (final s in sales) PurchaseTile(purchase: s)],
              ),
      ),
    );
  }
}

class PurchaseTile extends StatelessWidget {
  const PurchaseTile({super.key, required this.purchase});
  final Purchase purchase;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.card,
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(
              purchase.isCancelled ? Icons.cancel_outlined : Icons.shopping_cart_outlined,
              color: purchase.isCancelled ? AppColors.warning : AppColors.success),
          title: Text(purchase.partyName ?? 'খোলা বাজার'),
          subtitle: Text([
            formatDateTimeBn(purchase.createdAt),
            if (purchase.isCancelled) 'বাতিল',
            if (!purchase.isCancelled && purchase.duePaisa > 0)
              'বাকি ${formatTaka(purchase.duePaisa)}',
          ].join(' · ')),
          trailing: Text(
            formatTaka(purchase.totalPaisa),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: purchase.isCancelled ? TextDecoration.lineThrough : null,
            ),
          ),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => PurchaseDetailScreen(purchaseId: purchase.id))),
        ),
      );
}
