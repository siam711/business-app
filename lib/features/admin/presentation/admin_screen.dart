import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/admin_providers.dart';
import '../domain/admin.dart';

/// অ্যাপের মালিকের নিয়ন্ত্রণ পাতা: সারসংক্ষেপ, নোটিশ, সাপোর্ট, গ্রাহক।
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('অ্যাডমিন'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'সারসংক্ষেপ'),
              Tab(text: 'নোটিশ'),
              Tab(text: 'সাপোর্ট'),
              Tab(text: 'গ্রাহক'),
            ],
          ),
        ),
        body: const TabBarView(children: [
          _OverviewTab(),
          _NoticesTab(),
          _SupportTab(),
          _UsersTab(),
        ]),
      ),
    );
  }
}

Widget _loadError(VoidCallback retry) => Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('লোড করা যায়নি। ইন্টারনেট দেখুন।'),
        TextButton(onPressed: retry, child: const Text('আবার চেষ্টা')),
      ]),
    );

String _n(int v) => toBanglaDigits('$v');

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(adminOverviewProvider);
    return o.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => _loadError(() => ref.invalidate(adminOverviewProvider)),
      data: (d) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(adminOverviewProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final e in [
              ('মোট গ্রাহক (অ্যাকাউন্ট)', d.users, Icons.people_outline),
              ('ব্যবসা খুলেছে', d.businesses, Icons.storefront_outlined),
              ('ব্যাকআপ নিয়েছে', d.backups, Icons.cloud_done_outlined),
              ('উত্তরের অপেক্ষায় সাপোর্ট', d.openSupport, Icons.support_agent),
            ])
              Card(
                color: AppColors.card,
                child: ListTile(
                  leading: Icon(e.$3, color: AppColors.darkOrange),
                  title: Text(e.$1),
                  trailing: Text(_n(e.$2),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoticesTab extends ConsumerWidget {
  const _NoticesTab();

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final body = TextEditingController();
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('নতুন নোটিশ'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: title,
                maxLength: 120,
                decoration: InputDecoration(
                    labelText: 'শিরোনাম', errorText: err),
              ),
              TextField(
                controller: body,
                maxLength: 1000,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'বিস্তারিত (ঐচ্ছিক)'),
              ),
              const Text('পাঠালে সব গ্রাহকের অ্যাপে দেখা যাবে।',
                  style: TextStyle(color: AppColors.secondaryText)),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল')),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isEmpty) {
                  setS(() => err = 'শিরোনাম লিখুন');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('সবাইকে পাঠান'),
            ),
          ],
        ),
      ),
    );
    final t = title.text;
    final b = body.text;
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).addNotice(t.trim(), b.trim());
      ref.invalidate(adminNoticesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('নোটিশ পাঠানো হয়েছে')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('পাঠানো যায়নি। আবার চেষ্টা করুন।')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminNoticesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('নতুন নোটিশ'),
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _loadError(() => ref.invalidate(adminNoticesProvider)),
        data: (items) => items.isEmpty
            ? const Center(child: Text('কোনো নোটিশ নেই'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  for (final n in items)
                    Card(
                      color: AppColors.card,
                      child: SwitchListTile(
                        title: Text(n.title,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${formatDateTimeBn(n.createdAt)}${n.body == null ? '' : '\n${n.body}'}'),
                        isThreeLine: n.body != null,
                        value: n.active,
                        onChanged: (v) async {
                          await ref
                              .read(adminRepositoryProvider)
                              .setNoticeActive(n.id, v);
                          ref.invalidate(adminNoticesProvider);
                        },
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('সুইচ বন্ধ করলে নোটিশটি গ্রাহকের অ্যাপ থেকে সরে যায়।',
                        style: TextStyle(color: AppColors.secondaryText)),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SupportTab extends ConsumerWidget {
  const _SupportTab();

  Future<void> _reply(
      BuildContext context, WidgetRef ref, AdminSupportItem s) async {
    final ctrl = TextEditingController(text: s.reply ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.fullName ?? 'গ্রাহক'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.message),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  maxLength: 1000,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'আপনার উত্তর'),
                ),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('উত্তর পাঠান')),
        ],
      ),
    );
    final text = ctrl.text.trim();
    if (ok != true) return;
    if (text.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('উত্তর লিখুন')));
      }
      return;
    }
    try {
      await ref.read(adminRepositoryProvider).reply(s.id, text);
      ref.invalidate(adminSupportProvider);
      ref.invalidate(adminOverviewProvider);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('পাঠানো যায়নি। আবার চেষ্টা করুন।')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminSupportProvider);
    return list.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => _loadError(() => ref.invalidate(adminSupportProvider)),
      data: (items) => items.isEmpty
          ? const Center(child: Text('কোনো বার্তা নেই'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final s in items)
                  Card(
                    color: AppColors.card,
                    child: ListTile(
                      onTap: () => _reply(context, ref, s),
                      leading: Icon(
                          s.answered ? Icons.check_circle : Icons.mark_email_unread,
                          color: s.answered ? AppColors.success : AppColors.warning),
                      title: Text(s.message,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                          '${s.fullName ?? 'অজানা'} · ${s.phone ?? ''}\n${formatDateTimeBn(s.createdAt)}'
                          '${s.answered ? '\nউত্তর: ${s.reply}' : ''}'),
                      isThreeLine: true,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _UsersTab extends ConsumerWidget {
  const _UsersTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminUsersProvider);
    return list.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => _loadError(() => ref.invalidate(adminUsersProvider)),
      data: (items) => items.isEmpty
          ? const Center(child: Text('কোনো গ্রাহক নেই'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final u in items)
                  Card(
                    color: AppColors.card,
                    child: ListTile(
                      title: Text(u.fullName ?? u.email ?? 'নামহীন',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${u.businessName ?? 'ব্যবসা খোলেনি'}\n'
                          '${u.phone ?? ''} · ${u.email ?? ''}\n'
                          'যোগ: ${formatDateTimeBn(u.joinedAt)}'),
                      isThreeLine: true,
                      trailing: Icon(
                          u.lastBackupAt == null
                              ? Icons.cloud_off_outlined
                              : Icons.cloud_done_outlined,
                          color: u.lastBackupAt == null
                              ? AppColors.secondaryText
                              : AppColors.success),
                    ),
                  ),
              ],
            ),
    );
  }
}
