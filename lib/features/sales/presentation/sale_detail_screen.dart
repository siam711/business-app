import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/share/document_preview_screen.dart';
import '../../business/application/business_providers.dart';
import '../application/sales_providers.dart';
import 'receipt_document.dart';

class SaleDetailScreen extends ConsumerWidget {
  const SaleDetailScreen({super.key, required this.saleId});
  final String saleId;

  Future<void> _cancel(BuildContext c, WidgetRef ref) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: const Text('বিক্রি বাতিল করবেন?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('স্টক ফিরে আসবে, নগদ ও কাস্টমারের বাকি উল্টে যাবে।'),
            const SizedBox(height: 10),
            TextField(
              controller: reason,
              decoration: const InputDecoration(labelText: 'বাতিলের কারণ'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('হ্যাঁ, বাতিল করুন')),
        ],
      ),
    );
    final text = reason.text;
    reason.dispose();
    if (ok != true || !c.mounted) return;
    try {
      await ref.read(salesRepositoryProvider).cancelSale(saleId, reason: text);
    } on AppException catch (e) {
      if (c.mounted) {
        ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(myBusinessProvider);
    final sale = ref.watch(saleProvider(saleId)).valueOrNull;
    if (sale == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('বিক্রি')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('বিক্রির বিস্তারিত'),
        actions: [
          IconButton(
            tooltip: 'রসিদ শেয়ার',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              final name = ref.read(myBusinessProvider).valueOrNull?.name ??
                  'আমার দোকান';
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => DocumentPreviewScreen(
                  title: 'রসিদ',
                  docWidth: ReceiptDocument.width,
                  fileBase: 'khatazo-receipt-${sale.id.substring(0, 8)}',
                  document: ReceiptDocument(businessName: name, sale: sale),
                ),
              ));
            },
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
                  if (sale.isCancelled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                          'বাতিল: ${sale.cancelReason ?? ''}',
                          style: const TextStyle(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w700)),
                    ),
                  Text(formatDateTimeBn(sale.createdAt),
                      style: const TextStyle(color: AppColors.secondaryText)),
                  Text('ক্রেতা: ${sale.partyName ?? 'নগদ ক্রেতা'}'),
                  const SizedBox(height: 12),
                  _row('মোট', formatTaka(sale.totalPaisa), bold: true),
                  _row('পরিশোধ (নগদ)', formatTaka(sale.paidPaisa)),
                  _row('বাকি', formatTaka(sale.duePaisa)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('পণ্য',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final i in sale.items)
            Card(
              color: AppColors.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(i.productName),
                subtitle: Text(
                    '${formatQuantity(i.qtyMilli)} × ${formatTaka(i.unitPricePaisa)}'),
                trailing: Text(formatTaka(i.linePaisa),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          if (!sale.isCancelled) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _cancel(context, ref),
              icon: const Icon(Icons.cancel_outlined, color: AppColors.warning),
              label: const Text('বিক্রি বাতিল করুন',
                  style: TextStyle(color: AppColors.warning)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l),
            Text(v,
                style: TextStyle(
                    fontSize: bold ? 20 : 15,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w600)),
          ],
        ),
      );
}
