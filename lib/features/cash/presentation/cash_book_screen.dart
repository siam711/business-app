import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/cash_providers.dart';
import '../domain/cash_txn.dart';
import 'cash_txn_form_screen.dart';

/// নগদ টাকার হিসাব: বর্তমান নগদ, জমা ও খরচের তালিকা।
class CashBookScreen extends ConsumerWidget {
  const CashBookScreen({super.key});

  void _open(BuildContext c, CashTxnKind k) => Navigator.of(c).push(
      MaterialPageRoute(builder: (_) => CashTxnFormScreen(kind: k)));

  Future<void> _reverse(BuildContext c, WidgetRef ref, CashTxn t) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text('${t.kind.label} বাতিল করবেন?'),
        content: TextField(
          controller: reason,
          decoration: const InputDecoration(labelText: 'বাতিলের কারণ'),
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
      await ref.read(cashRepositoryProvider).reverse(t.id, reason: text);
    } on AppException catch (e) {
      if (c.mounted) {
        ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cash = ref.watch(cashBalanceProvider).valueOrNull;
    final txns = ref.watch(cashTxnsProvider).valueOrNull ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('নগদ টাকার হিসাব')),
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
                  const Text('বর্তমান নগদ',
                      style: TextStyle(color: AppColors.secondaryText)),
                  const SizedBox(height: 4),
                  Text(cash == null ? '—' : formatTaka(cash),
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: (cash ?? 0) < 0
                              ? AppColors.warning
                              : AppColors.text)),
                  const SizedBox(height: 4),
                  const Text(
                      'বিক্রিতে পাওয়া, কেনায় দেওয়া, জমা ও খরচ মিলিয়ে। বাকি টাকা এতে ধরা হয় না।',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.secondaryText)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _open(context, CashTxnKind.deposit),
                  icon: const Icon(Icons.savings_outlined),
                  label: const Text('টাকা জমা'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _open(context, CashTxnKind.expense),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('খরচ যোগ করুন'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('জমা ও খরচ',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (txns.isEmpty)
            const Text('এখনো কোনো জমা বা খরচ নেই।',
                style: TextStyle(color: AppColors.secondaryText)),
          for (final t in txns)
            Card(
              color: AppColors.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  t.kind == CashTxnKind.deposit
                      ? Icons.savings_outlined
                      : Icons.receipt_long_outlined,
                  color: t.kind == CashTxnKind.deposit
                      ? AppColors.success
                      : AppColors.warning,
                ),
                title: Text(t.kind == CashTxnKind.expense
                    ? (t.category?.label ?? 'খরচ')
                    : 'টাকা জমা'),
                subtitle: Text([
                  formatDateTimeBn(t.createdAt),
                  if (t.note != null) t.note!,
                  if (t.reversed) 'বাতিল',
                ].join(' · ')),
                trailing: Text(
                  '${t.kind == CashTxnKind.deposit ? '+' : '-'}${formatTaka(t.amountPaisa)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: t.reversed ? TextDecoration.lineThrough : null,
                    color: t.kind == CashTxnKind.deposit
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
                onLongPress: t.reversed ? null : () => _reverse(context, ref, t),
              ),
            ),
          if (txns.any((t) => !t.reversed))
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('বাতিল করতে লেনদেনটি চেপে ধরে রাখুন।',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.secondaryText)),
            ),
        ],
      ),
    );
  }
}
