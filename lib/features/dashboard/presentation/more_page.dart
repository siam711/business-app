import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_providers.dart';
import '../../business/domain/business.dart';
import '../../admin/application/admin_providers.dart';
import '../../admin/presentation/admin_screen.dart';
import '../../amol/amol_screen.dart';
import '../../backup/presentation/backup_screen.dart';
import '../../privacy/privacy_screen.dart';
import '../../push/push_service.dart';
import '../../backup/application/auto_backup.dart';
import '../../business/application/shop_photo.dart';
import '../../parties/application/entry_photo.dart';
import '../../parties/presentation/party_avatar.dart';
import '../../backup/application/backup_providers.dart';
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

  Future<void> _pickShopPhoto(BuildContext context, WidgetRef ref) async {
    final has = ref.read(shopPhotoProvider(business.id)) != null;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text('দোকানের প্রোফাইল ছবি',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          ListTile(
              key: const Key('shopPhotoCamera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('ক্যামেরা'),
              onTap: () => Navigator.pop(ctx, 'camera')),
          ListTile(
              key: const Key('shopPhotoGallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('গ্যালারি'),
              onTap: () => Navigator.pop(ctx, 'gallery')),
          if (has)
            ListTile(
                key: const Key('shopPhotoRemove'),
                leading: const Icon(Icons.delete_outline),
                title: const Text('ছবি সরান'),
                onTap: () => Navigator.pop(ctx, 'remove')),
        ]),
      ),
    );
    if (choice == null) return;
    if (choice == 'remove') {
      saveShopPhoto(ref, business.id, null);
      return;
    }
    try {
      final path = await ref.read(entryPhotoPickerProvider)(choice == 'camera');
      if (path != null) saveShopPhoto(ref, business.id, path);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ছবি নেওয়া যায়নি। আবার চেষ্টা করুন।')));
      }
    }
  }

  /// শেষ ব্যাকআপের পর নতুন হিসাব জমেছে কি না (ভুল হলে false ধরে)।
  Future<bool> _hasUnbacked(WidgetRef ref) async {
    try {
      final rows = await ref.read(localSnapshotProvider).countRows();
      if (rows == 0) return false;
      return AutoBackupPrefs.lastOk == null || AutoBackupPrefs.rowsAtOk != rows;
    } catch (_) {
      return false;
    }
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final unbacked = await _hasUnbacked(ref);
    if (!context.mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লগআউট'),
        content: Text(unbacked
            ? 'শেষ ব্যাকআপের পর নতুন হিসাব ক্লাউডে জমা হয়নি। আগে ব্যাকআপ নিয়ে নেওয়া ভালো।\n'
                'লগআউট করলে ফোনের হিসাব মুছে যায় না, কিন্তু অ্যাপ আনইনস্টল করলে যায়।'
            : 'আপনি কি লগআউট করতে চান?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'no'),
            child: const Text('না'),
          ),
          if (unbacked)
            TextButton(
              key: const Key('backupThenLogout'),
              onPressed: () => Navigator.pop(ctx, 'backup'),
              child: const Text('ব্যাকআপ নিয়ে লগআউট'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'yes'),
            child: Text(unbacked ? 'ব্যাকআপ ছাড়াই' : 'হ্যাঁ'),
          ),
        ],
      ),
    );
    if (choice == 'backup') {
      try {
        await ref.read(backupServiceProvider).backupNow();
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('ব্যাকআপ নেওয়া যায়নি (ইন্টারনেট দেখুন)। লগআউট করা হয়নি।')));
        }
        return;
      }
    }
    if (choice == 'yes' || choice == 'backup') {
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
              leading: GestureDetector(
                key: const Key('shopPhotoBtn'),
                onTap: () => _pickShopPhoto(context, ref),
                child: Stack(clipBehavior: Clip.none, children: [
                  PartyAvatar(
                      name: business.name,
                      photoPath: ref.watch(shopPhotoProvider(business.id)),
                      radius: 24),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                          color: AppColors.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 12, color: Colors.white),
                    ),
                  ),
                ]),
              ),
              title: Text(business.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${business.ownerName} · ${business.type.label}'
                '${business.address == null ? '' : '\n${business.address}'}',
              ),
              isThreeLine: business.address != null,
            ),
          ),
          const SizedBox(height: 16),
          for (final g in <(String, List<(IconData, String, Widget)>)>[
            ('ব্যবসা', [
              (Icons.inventory_2_rounded, 'পণ্য ও স্টক', const ProductsScreen()),
              (Icons.sell_rounded, 'বিক্রির তালিকা', const SalesListScreen()),
              (Icons.shopping_cart_rounded, 'কেনার তালিকা', const PurchasesListScreen()),
              (Icons.notifications_active_rounded, 'তাগাদা পাঠাই', const RemindersScreen()),
              (Icons.calculate_rounded, 'হিসাবের ক্যালকুলেটর', const CalculatorScreen()),
              (Icons.auto_awesome_rounded, 'ব্যবসায় বরকতের আমল', const AmolScreen()),
            ]),
            ('বিশ্লেষণ', [
              (Icons.star_rounded, 'জনপ্রিয় পণ্য', const ProductRankingScreen(popular: true)),
              (Icons.trending_down_rounded, 'কম বিক্রি পণ্য', const ProductRankingScreen(popular: false)),
              (Icons.flag_rounded, 'ব্যবসার পরিকল্পনা', const PlanScreen()),
            ]),
            ('নিরাপত্তা ও ব্যাকআপ', [
              (Icons.cloud_done_rounded, 'ডেটা ব্যাকআপ ও পুনরুদ্ধার', const BackupScreen()),
              (Icons.lock_rounded, 'নিরাপত্তা পিন', const PinSettingsScreen()),
            ]),
            ('অ্যাকাউন্ট', [
              (Icons.workspace_premium_rounded, 'সাবস্ক্রিপশন', const SubscriptionScreen()),
              (Icons.verified_user_rounded, 'প্রাইভেসি পলিসি', const PrivacyScreen()),
            ]),
          ]) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 0, 6),
              child: Text(g.$1,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondaryText)),
            ),
            Card(
              color: AppColors.card,
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (var i = 0; i < g.$2.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF0508F), AppColors.primary],
                        ),
                      ),
                      child: Icon(g.$2[i].$1, size: 20, color: Colors.white),
                    ),
                    title: Text(g.$2[i].$2),
                    trailing: goldLocks.containsKey(g.$2[i].$2) && locked
                        ? const Icon(Icons.lock_outline, size: 20, color: Color(0xFFE2126D))
                        : const Icon(Icons.chevron_right),
                    onTap: () async {
                      final feature = goldLocks[g.$2[i].$2];
                      if (feature != null && !await goldOpen(context, ref, feature)) return;
                      if (!context.mounted) return;
                      await Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => g.$2[i].$3));
                    },
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 16),
          ],
          if (ref.watch(isAdminProvider).valueOrNull == true) ...[
            Card(
              color: AppColors.card,
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined,
                    color: AppColors.primary),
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
