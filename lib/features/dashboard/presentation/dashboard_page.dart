import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../announcements/application/announcement_providers.dart';
import '../../business/domain/business.dart';
import '../../products/presentation/product_form_screen.dart';
import '../../products/presentation/products_screen.dart';
import 'widgets/soon.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.business});
  final Business business;

  void _push(BuildContext c, Widget w) =>
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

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
                        ),
                        const SizedBox(height: 20),
                        const _SectionTitle('আমার ব্যবসা'),
                        _Features(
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
                    const Positioned(
                      right: 16,
                      bottom: 16,
                      child: Soon(child: _AddPartyButton()),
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
  const _AddPartyButton();

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.darkOrange,
        borderRadius: BorderRadius.circular(28),
        elevation: 3,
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow();

  Widget _cell(String label, IconData icon) => Expanded(
        child: _Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: AppColors.darkOrange),
              const SizedBox(height: 8),
              const Text('—',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text)),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryText)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Soon(
        child: Row(
          children: [
            _cell('আজকের বিক্রি', Icons.shopping_bag_outlined),
            const SizedBox(width: 8),
            _cell('বর্তমান নগদ', Icons.account_balance_wallet_outlined),
            const SizedBox(width: 8),
            _cell('আজকের লাভ', Icons.trending_up),
          ],
        ),
      );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onAddProduct});
  final VoidCallback onAddProduct;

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
      item('বিক্রি করুন', Icons.sell_outlined),
      item('পণ্য কিনুন', Icons.shopping_cart_outlined),
      item('কাস্টমার যোগ করুন', Icons.person_add_alt_outlined),
      item('নতুন পণ্য যোগ করুন', Icons.add_box_outlined, onTap: onAddProduct),
      item('টাকা জমা', Icons.savings_outlined),
      item('খরচ যোগ করুন', Icons.receipt_long_outlined),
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
  const _Features({required this.onProducts});
  final VoidCallback onProducts;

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
        item('নগদ টাকার হিসাব', Icons.payments_outlined),
        item('হিসাবের ক্যালকুলেটর', Icons.calculate_outlined),
        item('তাগাদা পাঠাই', Icons.notifications_active_outlined),
        item('জনপ্রিয় পণ্য', Icons.star_outline),
        item('কম বিক্রি পণ্য', Icons.trending_down),
        item('ব্যবসার পরিকল্পনা', Icons.flag_outlined),
      ],
    );
  }
}

class _DuesCards extends StatelessWidget {
  const _DuesCards();

  Widget _card(String label, Color color) => Expanded(
        child: _Tile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.secondaryText)),
              const SizedBox(height: 6),
              Text('—',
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
  Widget build(BuildContext context) => Soon(
        child: Row(
          children: [
            _card('আমার পাওনা', AppColors.success),
            const SizedBox(width: 8),
            _card('আমার দেনা', AppColors.warning),
          ],
        ),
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

class _PartiesTabs extends StatelessWidget {
  const _PartiesTabs();

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              labelColor: AppColors.darkOrange,
              unselectedLabelColor: AppColors.secondaryText,
              indicatorColor: AppColors.primary,
              tabs: [Tab(text: 'কাস্টমার'), Tab(text: 'সাপ্লায়ার')],
            ),
            SizedBox(
              height: 90,
              child: TabBarView(
                children: [
                  _empty('কাস্টমারের তালিকা এখানে দেখা যাবে'),
                  _empty('সাপ্লায়ারের তালিকা এখানে দেখা যাবে'),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _empty(String text) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, style: const TextStyle(color: AppColors.secondaryText)),
            const SizedBox(height: 6),
            const SoonBadge(),
          ],
        ),
      );
}

class _RecentTransactions extends StatelessWidget {
  const _RecentTransactions();

  @override
  Widget build(BuildContext context) => _Tile(
        child: const Row(
          children: [
            Icon(Icons.history, color: AppColors.secondaryText),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'বিক্রি, কেনা, জমা ও খরচের তালিকা এখানে দেখা যাবে',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            ),
            SoonBadge(),
          ],
        ),
      );
}
