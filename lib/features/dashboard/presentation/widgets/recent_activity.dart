import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../cash/application/cash_providers.dart';
import '../../../cash/domain/cash_txn.dart';
import '../../../cash/presentation/cash_book_screen.dart';
import '../../../purchases/application/purchases_providers.dart';
import '../../../purchases/presentation/purchase_detail_screen.dart';
import '../../../purchases/presentation/purchases_list_screen.dart';
import '../../../sales/application/sales_providers.dart';
import '../../../sales/presentation/sale_detail_screen.dart';
import '../../../sales/presentation/sales_list_screen.dart';

class _Activity {
  _Activity(this.title, this.date, this.amount, this.icon, this.color, this.open);
  final String title;
  final DateTime date;
  final String amount;
  final IconData icon;
  final Color color;
  final Widget Function() open;
}

/// বিক্রি, কেনা, জমা ও খরচ একসঙ্গে, নতুন আগে।
class RecentActivityList extends ConsumerWidget {
  const RecentActivityList({super.key, this.limit = 30});
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = <_Activity>[
      for (final s in ref.watch(recentSalesProvider(limit)).valueOrNull ?? [])
        if (!s.isCancelled)
          _Activity('বিক্রি · ${s.partyName ?? 'নগদ ক্রেতা'}', s.createdAt,
              '+${formatTaka(s.totalPaisa)}', Icons.sell_outlined,
              AppColors.success, () => SaleDetailScreen(saleId: s.id)),
      for (final p in ref.watch(recentPurchasesProvider(limit)).valueOrNull ?? [])
        if (!p.isCancelled)
          _Activity('কেনা · ${p.partyName ?? 'খোলা বাজার'}', p.createdAt,
              '-${formatTaka(p.totalPaisa)}', Icons.shopping_cart_outlined,
              AppColors.warning, () => PurchaseDetailScreen(purchaseId: p.id)),
      for (final t in ref.watch(cashTxnsProvider).valueOrNull ?? [])
        if (!t.reversed)
          _Activity(
              t.kind == CashTxnKind.deposit
                  ? 'টাকা জমা'
                  : 'খরচ · ${t.category?.label ?? ''}',
              t.createdAt,
              '${t.kind == CashTxnKind.deposit ? '+' : '-'}${formatTaka(t.amountPaisa)}',
              t.kind == CashTxnKind.deposit
                  ? Icons.savings_outlined
                  : Icons.receipt_long_outlined,
              t.kind == CashTxnKind.deposit
                  ? AppColors.success
                  : AppColors.warning,
              () => const CashBookScreen()),
    ]..sort((a, b) => b.date.compareTo(a.date));
    final shown = items.take(limit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('এখনো কোনো লেনদেন নেই',
                  style: TextStyle(color: AppColors.secondaryText)),
            ),
          )
        else
          for (final a in shown)
            Card(
              color: AppColors.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(a.icon, color: a.color),
                title: Text(a.title),
                subtitle: Text(formatDateTimeBn(a.date)),
                trailing: Text(a.amount,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: a.color)),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => a.open())),
              ),
            ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const SalesListScreen())),
              child: const Text('বিক্রির তালিকা ›'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const PurchasesListScreen())),
              child: const Text('কেনার তালিকা ›'),
            ),
          ],
        ),
      ],
    );
  }
}
