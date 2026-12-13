import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../announcements/application/announcement_providers.dart';
import '../../amol/todays_amol_card.dart';
import '../../backup/presentation/backup_reminder.dart';
import '../../business/application/shop_photo.dart';
import '../../parties/presentation/party_avatar.dart';
import '../../banners/application/banner_providers.dart';
import '../../banners/presentation/banner_carousel.dart';
import '../../announcements/presentation/notifications_screen.dart';
import '../../support/presentation/support_screen.dart';
import '../../business/domain/business.dart';
import '../../business/presentation/business_switcher_sheet.dart';
import '../../cash/application/cash_providers.dart';
import '../../cash/domain/cash_txn.dart';
import '../../cash/presentation/cash_book_screen.dart';
import '../../cash/presentation/cash_txn_form_screen.dart';
import '../../parties/application/party_providers.dart';
import '../../parties/domain/party.dart';
import '../../parties/presentation/parties_page.dart';
import '../../parties/presentation/party_detail_screen.dart';
import '../../parties/presentation/party_form_screen.dart';
import '../../products/presentation/product_form_screen.dart';
import '../../products/presentation/products_screen.dart';
import '../../purchases/presentation/purchase_screen.dart';
import '../../sales/application/sales_providers.dart';
import '../../sales/presentation/sale_screen.dart';
import '../../sales/presentation/sales_list_screen.dart';

const _avatarColors = [
  Color(0xFFD9F5DD),
  Color(0xFFFFF3C4),
  Color(0xFFE3ECFF),
  Color(0xFFFFE0E3),
  Color(0xFFE6F4FF),
];

/// হোম: ওপরে রঙিন হেডার, নিচে সাদা শিটে শর্টকাট, মোট পাওনা/দেনা, খোঁজা ও তালিকা।
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key, required this.business});
  final Business business;

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  PartyKind _kind = PartyKind.customer;
  String _query = '';
  bool _byDue = false;

  void _push(Widget w) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  Future<void> _addParty() async {
    final kind = await showDialog<PartyKind>(
      context: context,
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
    if (kind != null && mounted) _push(PartyFormScreen(kind: kind));
  }

  Future<void> _showNotice() async {
    final n = ref.read(latestAnnouncementProvider).valueOrNull;
    if (n == null) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(n.title),
        content: n.body == null ? null : Text(n.body!),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('ঠিক আছে')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(latestAnnouncementProvider).valueOrNull;
    final banners = ref.watch(activeBannersProvider).valueOrNull ?? const [];
    final hasBanners = banners.isNotEmpty;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            color: AppColors.primary,
            child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 10, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        key: const Key('businessPill'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => showBusinessSwitcher(context),
                        child: _BusinessPill(business: widget.business),
                      ),
                    ),
                  ),
                  _HeaderIcon(
                    icon: Icons.notifications_none,
                    tooltip: 'নোটিফিকেশন',
                    badge: ref.watch(unreadNoticeCountProvider),
                    onTap: () => _push(const NotificationsScreen()),
                  ),
                  const SizedBox(width: 2),
                  _HeaderIcon(
                    icon: Icons.support_agent,
                    tooltip: 'সাপোর্ট',
                    onTap: () => _push(const SupportScreen()),
                  ),
                ],
              ),
            ),
          ),
          ),
          if (notice != null)
            InkWell(
              onTap: _showNotice,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                color: AppColors.primarySoft,
                child: Row(
                  children: [
                    const Icon(Icons.campaign_outlined, color: AppColors.text),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(notice.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    const Icon(Icons.arrow_forward, color: AppColors.text),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ColoredBox(
              color: notice != null ? AppColors.primarySoft : AppColors.primary,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  child: Stack(
                    children: [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        children: [
                          const BackupReminderCard(),
                          if (hasBanners)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: BannerCarousel(banners: banners),
                            ),
                          _Shortcuts(
                            onSell: () => _push(const SaleScreen()),
                            onBuy: () => _push(const PurchaseScreen()),
                            onDeposit: () => _push(const CashTxnFormScreen(
                                kind: CashTxnKind.deposit)),
                            onExpense: () => _push(const CashTxnFormScreen(
                                kind: CashTxnKind.expense)),
                            onCash: () => _push(const CashBookScreen()),
                            onProducts: () => _push(const ProductsScreen()),
                            onAddCustomer: () => _push(const PartyFormScreen(
                                kind: PartyKind.customer)),
                            onAddProduct: () =>
                                _push(const ProductFormScreen()),
                          ),
                          const TodaysAmolCard(),
                          const SizedBox(height: 4),
                          _Totals(
                            onReceivable: () => _push(const PartiesPage(
                                initialKind: PartyKind.customer)),
                            onPayable: () => _push(const PartiesPage(
                                initialKind: PartyKind.supplier)),
                          ),
                          const SizedBox(height: 10),
                          const _TodayStats(),
                          const SizedBox(height: 16),
                          _SearchRow(
                            byDue: _byDue,
                            onChanged: (v) => setState(() => _query = v),
                            onSort: () => setState(() => _byDue = !_byDue),
                          ),
                          const SizedBox(height: 12),
                          _KindTabs(
                            kind: _kind,
                            onChanged: (k) => setState(() => _kind = k),
                          ),
                          const SizedBox(height: 4),
                          _PartyRows(
                            kind: _kind,
                            query: _query,
                            byDue: _byDue,
                          ),
                        ],
                      ),
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: FloatingActionButton(
                          heroTag: null,
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          tooltip: 'নতুন কাস্টমার/সাপ্লায়ার',
                          onPressed: _addParty,
                          child: const Icon(Icons.person_add_alt_1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon(
      {required this.icon,
      required this.tooltip,
      required this.onTap,
      this.badge = 0});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 34,
                  height: 26,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Icon(icon, color: Colors.white, size: 22),
                      if (badge > 0)
                        Positioned(
                          right: -2,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            constraints: const BoxConstraints(minWidth: 15),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(toBanglaDigits('$badge'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 9.5,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary)),
                          ),
                        ),
                    ],
                  ),
                ),
                Text(tooltip,
                    style: const TextStyle(color: Colors.white, fontSize: 11)),
              ],
            ),
          ),
        ),
      );
}

class _BusinessPill extends ConsumerWidget {
  const _BusinessPill({required this.business});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(shopPhotoProvider(business.id));
    final name = business.name.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(photo == null ? 14 : 5, 5, 8, 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (photo != null) ...[
                PartyAvatar(
                    key: const Key('shopPhotoPill'),
                    name: name,
                    photoPath: photo,
                    radius: 15),
                const SizedBox(width: 8),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.keyboard_arrow_down, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(business.type.label,
              style: const TextStyle(color: Colors.white, fontSize: 11.5)),
        ),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({
    required this.onSell,
    required this.onBuy,
    required this.onDeposit,
    required this.onExpense,
    required this.onCash,
    required this.onProducts,
    required this.onAddCustomer,
    required this.onAddProduct,
  });
  final VoidCallback onSell,
      onBuy,
      onDeposit,
      onExpense,
      onCash,
      onProducts,
      onAddCustomer,
      onAddProduct;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, IconData icon, Color color, VoidCallback onTap) =>
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(color, Colors.white, 0.28)!,
                      color,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: color.withValues(alpha: 0.30),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Icon(icon, size: 25, color: Colors.white),
              ),
              const SizedBox(height: 5),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.text)),
            ],
          ),
        );
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 2,
      crossAxisSpacing: 4,
      childAspectRatio: 0.92,
      children: [
        item('বিক্রি করুন', Icons.sell_rounded, const Color(0xFF27934A), onSell),
        item('পণ্য কিনুন', Icons.shopping_cart_rounded, const Color(0xFFF08A24), onBuy),
        item('টাকা জমা', Icons.savings_rounded, AppColors.primary, onDeposit),
        item('খরচ যোগ', Icons.receipt_long_rounded, const Color(0xFFD9534F), onExpense),
        item('নগদ টাকা', Icons.account_balance_wallet_rounded, const Color(0xFF2F6FED), onCash),
        item('স্টক', Icons.inventory_2_rounded, const Color(0xFF8E5BD6), onProducts),
        item('নতুন কাস্টমার', Icons.person_add_alt_1_rounded, const Color(0xFF0F9D9A), onAddCustomer),
        item('পণ্য যোগ', Icons.add_box_rounded, const Color(0xFFD99A00), onAddProduct),
      ],
    );
  }
}

class _Totals extends ConsumerWidget {
  const _Totals({required this.onReceivable, required this.onPayable});
  final VoidCallback onReceivable;
  final VoidCallback onPayable;

  Widget _half(String label, int? v, Color color, VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(v == null ? '—' : formatTaka(v),
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: color)),
                ),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) => IntrinsicHeight(
        child: Row(
          children: [
            _half('আমার পাওনা',
                ref.watch(totalOutstandingProvider(PartyKind.customer)),
                AppColors.success, onReceivable),
            const VerticalDivider(width: 1, thickness: 1),
            _half('আমার দেনা',
                ref.watch(totalOutstandingProvider(PartyKind.supplier)),
                AppColors.primary, onPayable),
          ],
        ),
      );
}

/// আজকের বিক্রি, বর্তমান নগদ ও আজকের লাভ আলাদা সংখ্যায়।
class _TodayStats extends ConsumerWidget {
  const _TodayStats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(salesTodayProvider).valueOrNull;
    final cash = ref.watch(cashBalanceProvider).valueOrNull;
    final expenses = ref.watch(todayExpensesProvider).valueOrNull;
    final profit =
        today == null || expenses == null ? null : today.profitPaisa - expenses;

    Widget cell(String label, int? v, {VoidCallback? onTap}) => Expanded(
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(v == null ? '—' : formatTaka(v),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.secondaryText)),
                ],
              ),
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          cell('আজকের বিক্রি', today?.salesPaisa,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const SalesListScreen()))),
          cell('বর্তমান নগদ', cash,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const CashBookScreen()))),
          cell('আজকের লাভ', profit),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow(
      {required this.byDue, required this.onChanged, required this.onSort});
  final bool byDue;
  final ValueChanged<String> onChanged;
  final VoidCallback onSort;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: 'খোঁজ',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF1F1F1),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: byDue ? AppColors.primarySoft : const Color(0xFFF1F1F1),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: byDue ? 'নাম অনুযায়ী সাজান' : 'বেশি বাকি আগে',
              icon: const Icon(Icons.swap_vert),
              onPressed: onSort,
            ),
          ),
        ],
      );
}

class _KindTabs extends ConsumerWidget {
  const _KindTabs({required this.kind, required this.onChanged});
  final PartyKind kind;
  final ValueChanged<PartyKind> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget tab(PartyKind k) {
      final n = ref.watch(partiesProvider(k)).valueOrNull?.length;
      final active = k == kind;
      return InkWell(
        onTap: () => onChanged(k),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text(
            '${k.label} ${n == null ? '' : toBanglaDigits('$n')}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              color: active ? AppColors.primary : AppColors.secondaryText,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(PartyKind.customer),
        const Text(' / ', style: TextStyle(color: AppColors.secondaryText)),
        tab(PartyKind.supplier),
      ],
    );
  }
}

class _PartyRows extends ConsumerWidget {
  const _PartyRows(
      {required this.kind, required this.query, required this.byDue});
  final PartyKind kind;
  final String query;
  final bool byDue;

  String _days(DateTime? d) {
    if (d == null) return '';
    final n = DateTime.now().difference(d).inDays;
    return n <= 0 ? 'আজ' : '${toBanglaDigits('$n')} দিন';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(partiesProvider(kind)).valueOrNull ?? [];
    final q = query.trim().toLowerCase();
    var list = q.isEmpty
        ? all.toList()
        : all
            .where((p) =>
                p.name.toLowerCase().contains(q) ||
                (p.phone ?? '').contains(q))
            .toList();
    if (byDue) list.sort((a, b) => b.balancePaisa.compareTo(a.balancePaisa));

    if (list.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            q.isEmpty
                ? 'এখনো কোনো ${kind.label} নেই।\nনিচের বোতামে চেপে যোগ করুন।'
                : 'কিছু পাওয়া যায়নি',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.secondaryText),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final p in list)
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PartyDetailScreen(partyId: p.id))),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  PartyAvatar(
                    name: p.name,
                    photoPath: p.photoPath,
                    radius: 28,
                    background:
                        _avatarColors[p.name.length % _avatarColors.length],
                    foreground: Colors.black87,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w500)),
                        Text(_days(p.lastActivityAt),
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.secondaryText)),
                      ],
                    ),
                  ),
                  Text(
                    formatTaka(p.balancePaisa.abs()),
                    style: TextStyle(
                      fontSize: 16,
                      color: p.balancePaisa == 0
                          ? AppColors.secondaryText
                          : p.balancePaisa < 0
                              ? AppColors.success
                              : AppColors.primary,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
