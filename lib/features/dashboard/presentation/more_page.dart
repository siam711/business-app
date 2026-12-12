import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_providers.dart';
import '../../business/domain/business.dart';
import '../../admin/application/admin_providers.dart';
import '../../admin/presentation/admin_screen.dart';
import '../../backup/presentation/backup_screen.dart';
import '../../privacy/privacy_screen.dart';
import '../../push/push_service.dart';
import '../../security/pin_settings_screen.dart';
import '../../subscription/application/gold_gate.dart';
import '../../subscription/presentation/subscription_screen.dart';
import '../../products/presentation/products_screen.dart';
import '../../purchases/presentation/purchases_list_screen.dart';
import '../../sales/presentation/sales_list_screen.dart';
import '../../calculator/presentation/calculator_screen.dart';
import '../../plan/presentation/plan_screen.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../reports/presentation/product_ranking_screen.dart';

class MorePage extends ConsumerWidget {
  const MorePage({super.key, required this.business});
  final Business business;

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লগআউট'),
        content: const Text('আপনি কি লগআউট করতে চান?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(pushServiceProvider).unregister();
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const goldLocks = {
      'ব্যবসার পরিকল্পনা': GoldFeature.plan,
      'জনপ্রিয় পণ্য': GoldFeature.ranking,
      'কম বিক্রি পণ্য': GoldFeature.ranking,
    };
    final locked = ref.watch(goldLockedProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('আরও')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.card,
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.storefront, color: AppColors.darkOrange),
              title: Text(business.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${business.ownerName} · ${business.type.label}'
                '${business.address == null ? '' : '\n${business.address}'}',
              ),
              isThreeLine: business.address != null,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.card,
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.inventory_2_outlined,
                  color: AppColors.darkOrange),
              title: const Text('পণ্য ও স্টক'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProductsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final e in [
            (Icons.sell_outlined, 'বিক্রির তালিকা', const SalesListScreen()),
            (Icons.shopping_cart_outlined, 'কেনার তালিকা', const PurchasesListScreen()),
            (Icons.calculate_outlined, 'হিসাবের ক্যালকুলেটর', const CalculatorScreen()),
            (Icons.notifications_active_outlined, 'তাগাদা পাঠাই', const RemindersScreen()),
            (Icons.star_outline, 'জনপ্রিয় পণ্য', const ProductRankingScreen(popular: true)),
            (Icons.trending_down, 'কম বিক্রি পণ্য', const ProductRankingScreen(popular: false)),
            (Icons.flag_outlined, 'ব্যবসার পরিকল্পনা', const PlanScreen()),
            (Icons.workspace_premium_outlined, 'সাবস্ক্রিপশন', const SubscriptionScreen()),
            (Icons.cloud_upload_outlined, 'ডেটা ব্যাকআপ ও পুনরুদ্ধার', const BackupScreen()),
            (Icons.pin_outlined, 'নিরাপত্তা পিন', const PinSettingsScreen()),
            (Icons.privacy_tip_outlined, 'প্রাইভেসি পলিসি', const PrivacyScreen()),
          ]) ...[
            Card(
              color: AppColors.card,
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(e.$1, color: AppColors.darkOrange),
                title: Text(e.$2),
                trailing: goldLocks.containsKey(e.$2) && locked
                    ? const Icon(Icons.lock_outline, size: 20, color: Color(0xFFE2126D))
                    : const Icon(Icons.chevron_right),
                onTap: () async {
                  final feature = goldLocks[e.$2];
                  if (feature != null && !await goldOpen(context, ref, feature)) return;
                  if (!context.mounted) return;
                  await Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => e.$3));
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (ref.watch(isAdminProvider).valueOrNull == true) ...[
            Card(
              color: AppColors.card,
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined,
                    color: AppColors.darkOrange),
                title: const Text('অ্যাডমিন (শুধু মালিক)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminScreen()),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            color: AppColors.card,
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.logout, color: AppColors.warning),
              title: const Text('লগআউট'),
              onTap: () => _logout(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}
