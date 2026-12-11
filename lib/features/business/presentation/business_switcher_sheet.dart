import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/business_providers.dart';
import '../domain/business.dart';
import '../domain/business_repository.dart';
import 'business_setup_screen.dart';

/// দোকানের নামে চাপলে খোলে: ব্যবসার তালিকা, বদলানো, নতুন ব্যবসা, নাম/ঠিকানা বদল।
Future<void> showBusinessSwitcher(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => const _SwitcherSheet(),
    );

class _SwitcherSheet extends ConsumerWidget {
  const _SwitcherSheet();

  Future<void> _edit(BuildContext context, WidgetRef ref, Business b) async {
    final name = TextEditingController(text: b.name);
    final address = TextEditingController(text: b.address ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ব্যবসার তথ্য বদলান'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            key: const Key('editName'),
            controller: name,
            decoration: appInput(label: 'ব্যবসার নাম', icon: Icons.storefront_outlined),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('editAddress'),
            controller: address,
            decoration:
                appInput(label: 'ঠিকানা (ঐচ্ছিক)', icon: Icons.location_on_outlined),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('সংরক্ষণ করুন')),
        ],
      ),
    );
    final newName = name.text.trim();
    final newAddress = address.text.trim();
    name.dispose();
    address.dispose();
    if (ok != true || newName.isEmpty || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(businessRepositoryProvider).update(b.id,
          name: newName, address: newAddress.isEmpty ? null : newAddress);
      ref.invalidate(myBusinessesProvider);
      messenger.showSnackBar(const SnackBar(content: Text('সংরক্ষণ হয়েছে')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(myBusinessesProvider).valueOrNull ?? const <Business>[];
    final current = ref.watch(myBusinessProvider).valueOrNull;
    return SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(children: [
              Expanded(
                child: Text(
                    'ব্যবসা সমূহ (${toBanglaDigits('${list.length}')}/${toBanglaDigits('$maxBusinesses')})',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              if (current != null)
                OutlinedButton.icon(
                  key: const Key('editBusiness'),
                  onPressed: () => _edit(context, ref, current),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('সেটিংস'),
                ),
            ]),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (var i = 0; i < list.length; i++)
                _BusinessTile(
                  business: list[i],
                  primary: i == 0,
                  selected: list[i].id == current?.id,
                  onTap: () {
                    selectBusiness(ref, list[i].id);
                    Navigator.pop(context);
                  },
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                key: const Key('addBusiness'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: const StadiumBorder(),
                ),
                onPressed: list.length >= maxBusinesses
                    ? () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('সর্বোচ্চ ৫টি ব্যবসা খোলা যায়।')))
                    : () async {
                        final nav = Navigator.of(context);
                        final added = await nav.push<Business>(MaterialPageRoute(
                            builder: (_) => const BusinessSetupScreen(additional: true)));
                        if (added != null) {
                          selectBusiness(ref, added.id);
                          if (nav.mounted) nav.pop();
                        }
                      },
                child: const Text('+ নতুন ব্যবসা', style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _BusinessTile extends ConsumerWidget {
  const _BusinessTile({
    required this.business,
    required this.primary,
    required this.selected,
    required this.onTap,
  });
  final Business business;
  final bool primary;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(businessSummaryProvider(business.id)).valueOrNull;
    final sub = s == null
        ? business.type.label
        : 'কাস্টমার ${toBanglaDigits('${s.customers}')}, '
            'সাপ্লায়ার ${toBanglaDigits('${s.suppliers}')} | '
            'মোট পাবো ${formatTaka(s.dueToMePaisa)}';
    return Column(children: [
      ListTile(
        key: Key('biz_${business.id}'),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        title: Row(children: [
          Flexible(
            child: Text(business.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
          ),
          if (primary) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(6)),
              child: const Text('প্রাইমারি',
                  style: TextStyle(fontSize: 11, color: AppColors.primary)),
            ),
          ],
        ]),
        subtitle: Text(sub,
            style: const TextStyle(fontSize: 12, color: AppColors.secondaryText)),
        trailing: selected
            ? const Icon(Icons.check_circle, color: AppColors.success, size: 28)
            : const Icon(Icons.chevron_right),
      ),
      const Divider(height: 1),
    ]);
  }
}
