import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../announcements/application/announcement_providers.dart';
import '../../business/domain/business.dart';
import '../../../core/money/money_format.dart';
import '../../cash/application/cash_providers.dart';
import '../../cash/domain/cash_txn.dart';
import '../../cash/presentation/cash_book_screen.dart';
import '../../cash/presentation/cash_txn_form_screen.dart';
import '../../parties/application/party_providers.dart';
import '../../parties/domain/party.dart';
import '../../parties/presentation/parties_page.dart';
import '../../parties/presentation/party_form_screen.dart';
import '../../products/presentation/product_form_screen.dart';
import '../../purchases/application/purchases_providers.dart';
import '../../purchases/presentation/purchase_detail_screen.dart';
import '../../purchases/presentation/purchase_screen.dart';
import '../../purchases/presentation/purchases_list_screen.dart';
import '../../sales/application/sales_providers.dart';
import '../../sales/presentation/sale_detail_screen.dart';
import '../../sales/presentation/sale_screen.dart';
import '../../sales/presentation/sales_list_screen.dart';
import '../../products/presentation/products_screen.dart';
import 'widgets/soon.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.business});
  final Business business;

  void _push(BuildContext c, Widget w) =>
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

  Future<void> _addParty(BuildContext c) async {
    final kind = await showDialog<PartyKind>(
      context: c,
      builder: (ctx) => SimpleDialog(
        title: const Text('কাকে যোগ করবেন?'),
        children: [
          for (final k in PartyKind.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, k),
              child: Text(k.label, style: const TextStyle(fontSize: 16)),
            ),
        ],
      ),
    );
    if (kind != null && c.mounted) _push(c, PartyFormScreen(kind: kind));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Column(
        children: [
          // ছবির মতো: উপরে রঙিন অংশ (নাম + নোটিশ), নিচে গোলকোণা সাদা-ক্রিম শিট
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, Color(0xFFF2B36B)],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  children: [
                    _Header(business: business),
                    const _NoticeBanner(),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: Stack(
                  children: [
                    ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      children: [
                        const _SummaryRow(),
                        const SizedBox(height: 20),
                        const _SectionTitle('দ্রুত কাজ'),
                        _QuickActions(
                          onAddProduct: () =>
                              _push(context, const ProductFormScreen()),
                          onSell: () => _push(context, const SaleScreen()),
                          onBuy: () => _push(context, const PurchaseScreen()),
                          onDeposit: () => _push(context,
                              const CashTxnFormScreen(kind: CashTxnKind.deposit)),
                          onExpense: () => _push(context,
                              const CashTxnFormScreen(kind: CashTxnKind.expense)),
                          onAddCustomer: () => _push(context,
                              const PartyFormScreen(kind: PartyKind.customer)),
                        ),
                        const SizedBox(height: 20),
                        const _SectionTitle('আমার ব্যবসা'),
                        _Features(
                          onCash: () => _push(context, const CashBookScreen()),
                          onProducts: () =>
                              _push(context, const ProductsScreen()),
                        ),
                        const SizedBox(height: 20),
                        const _DuesCards(),
                        const SizedBox(height: 20),
                        const _SearchBar(),
                        const SizedBox(height: 16),
                        const _PartiesTabs(),
                        const SizedBox(height: 20),
                        const _SectionTitle('সাম্প্রতিক লেনদেন'),
                        const _RecentTransactions(),
                      ],
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: _AddPartyButton(onTap: () => _addParty(context)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPartyButton extends StatelessWidget {
  const _AddPartyButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.darkOrange,
        borderRadius: BorderRadius.circular(28),
        elevation: 3,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_add_alt_1, color: Colors.white),
              SizedBox(width: 8),
              Text('নতুন কাস্টমার/সাপ্লায়ার',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.text)),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.business});
  final Business business;

  @override
  Widget build(BuildContext context) {
    final initial =
        business.name.trim().isEmpty ? '?' : business.name.trim().characters.first;
    return Row(
      children: [
        // লোগো আপলোড এখনো নেই; নামের প্রথম অক্ষর দিয়ে ছোট চিহ্ন
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primary,
          child: Text(initial,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(business.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              Text(business.type.label,
                  style: const TextStyle(
                      fontSize: 12, color: Colors.white)),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoticeBanner extends ConsumerWidget {
  const _NoticeBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(latestAnnouncementProvider).valueOrNull;
    if (notice == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_outlined, color: AppColors.darkOrange),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notice.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.text)),
                if (notice.body != null && notice.body!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(notice.body!,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.secondaryText)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.child, this.onTap, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        elevation: 0.5,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(12),
            child: child,
          ),
        ),
      );
}

class _SummaryRow extends ConsumerWidget {
  const _SummaryRow();

  Widget _cell(String label, IconData icon, int? value,
          {VoidCallback? onTap, Color? color}) =>
      Expanded(
        child: _Tile(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: AppColors.darkOrange),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value == null ? '—' : formatTaka(value),
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: color ?? AppColors.text)),
              ),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryText)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(salesTodayProvider).valueOrNull;
    final cash = ref.watch(cashBalanceProvider).valueOrNull;
    final expenses = ref.watch(todayExpensesProvider).valueOrNull;
    // আজকের লাভ = বিক্রি থেকে লাভ − আজকের খরচ
    final profit =
        today == null || expenses == null ? null : today.profitPaisa - expenses;
    return Row(
      children: [
        _cell('আজকের বিক্রি', Icons.shopping_bag_outlined, today?.salesPaisa,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const SalesListScreen()))),
        const SizedBox(width: 8),
        _cell('বর্তমান নগদ', Icons.account_balance_wallet_outlined, cash,
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CashBookScreen()))),
        const SizedBox(width: 8),
        _cell('আজকের লাভ', Icons.trending_up, profit),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onBuy,
    required this.onDeposit,
    required this.onExpense,
    required this.onAddProduct,
    required this.onAddCustomer,
    required this.onSell,
  });
  final VoidCallback onSell;
  final VoidCallback onBuy;
  final VoidCallback onDeposit;
  final VoidCallback onExpense;
  final VoidCallback onAddProduct;
  final VoidCallback onAddCustomer;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, IconData icon, {VoidCallback? onTap}) {
      final tile = _Tile(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.text)),
          ],
        ),
      );
      return onTap == null ? Soon(child: tile) : tile;
    }

    final items = [
      item('বিক্রি করুন', Icons.sell_outlined, onTap: onSell),
      item('পণ্য কিনুন', Icons.shopping_cart_outlined, onTap: onBuy),
      item('কাস্টমার যোগ করুন', Icons.person_add_alt_outlined,
          onTap: onAddCustomer),
      item('নতুন পণ্য যোগ করুন', Icons.add_box_outlined, onTap: onAddProduct),
      item('টাকা জমা', Icons.savings_outlined, onTap: onDeposit),
      item('খরচ যোগ করুন', Icons.receipt_long_outlined,
          onTap: onExpense),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.05,
      children: items,
    );
  }
}

class _Features extends StatelessWidget {
  const _Features({required this.onProducts, required this.onCash});
  final VoidCallback onProducts;
  final VoidCallback onCash;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, IconData icon, {VoidCallback? onTap}) {
      final tile = _Tile(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: AppColors.darkOrange),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text)),
            ),
          ],
        ),
      );
      return onTap == null ? Soon(child: tile) : tile;
    }

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.6,
      children: [
        item('পণ্যের হিসাব', Icons.inventory_2_outlined, onTap: onProducts),
        item('নগদ টাকার হিসাব', Icons.payments_outlined, onTap: onCash),
        item('হিসাবের ক্যালকুলেটর', Icons.calculate_outlined),
        item('তাগাদা পাঠাই', Icons.notifications_active_outlined),
        item('জনপ্রিয় পণ্য', Icons.star_outline),
        item('কম বিক্রি পণ্য', Icons.trending_down),
        item('ব্যবসার পরিকল্পনা', Icons.flag_outlined),
      ],
    );
  }
}

class _DuesCards extends ConsumerWidget {
  const _DuesCards();

  Widget _card(BuildContext context, PartyKind kind, int? total, Color color) =>
      Expanded(
        child: _Tile(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => PartiesPage(initialKind: kind))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('আমার ${kind.balanceLabel}',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.secondaryText)),
              const SizedBox(height: 6),
              Text(total == null ? '—' : formatTaka(total),
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: color)),
              const SizedBox(height: 4),
              const Text('বিস্তারিত দেখুন ›',
                  style: TextStyle(fontSize: 12, color: AppColors.primary)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
        children: [
          _card(context, PartyKind.customer,
              ref.watch(totalOutstandingProvider(PartyKind.customer)),
              AppColors.success),
          const SizedBox(width: 8),
          _card(context, PartyKind.supplier,
              ref.watch(totalOutstandingProvider(PartyKind.supplier)),
              AppColors.warning),
        ],
      );
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) => Soon(
        child: _Tile(
          child: const Row(
            children: [
              Icon(Icons.search, color: AppColors.secondaryText),
              SizedBox(width: 8),
              Text('কাস্টমার, সাপ্লায়ার বা পণ্য খুঁজুন',
                  style: TextStyle(color: AppColors.secondaryText)),
            ],
          ),
        ),
      );
}

class _PartiesTabs extends StatefulWidget {
  const _PartiesTabs();

  @override
  State<_PartiesTabs> createState() => _PartiesTabsState();
}

class _PartiesTabsState extends State<_PartiesTabs>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kind = PartyKind.values[_tabs.index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _tabs,
          labelColor: AppColors.darkOrange,
          unselectedLabelColor: AppColors.secondaryText,
          indicatorColor: AppColors.primary,
          tabs: [for (final k in PartyKind.values) Tab(text: k.label)],
        ),
        const SizedBox(height: 12),
        PartyList(kind: kind, limit: 5),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PartiesPage(initialKind: kind))),
            child: const Text('সব দেখুন ›'),
          ),
        ),
      ],
    );
  }
}

class _Activity {
  _Activity(this.title, this.date, this.amount, this.icon, this.color, this.open);
  final String title;
  final DateTime date;
  final String amount;
  final IconData icon;
  final Color color;
  final Widget Function() open;
}

class _RecentTransactions extends ConsumerWidget {
  const _RecentTransactions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = <_Activity>[
      for (final s in ref.watch(recentSalesProvider(5)).valueOrNull ?? [])
        if (!s.isCancelled)
          _Activity('বিক্রি · ${s.partyName ?? 'নগদ ক্রেতা'}', s.createdAt,
              '+${formatTaka(s.totalPaisa)}', Icons.sell_outlined,
              AppColors.success, () => SaleDetailScreen(saleId: s.id)),
      for (final p in ref.watch(recentPurchasesProvider(5)).valueOrNull ?? [])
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
    final shown = items.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown.isEmpty)
          const _Tile(
            child: Row(
              children: [
                Icon(Icons.history, color: AppColors.secondaryText),
                SizedBox(width: 10),
                Expanded(
                  child: Text('এখনো কোনো লেনদেন নেই',
                      style: TextStyle(color: AppColors.secondaryText)),
                ),
              ],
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
