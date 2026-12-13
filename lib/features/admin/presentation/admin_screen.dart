import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../banners/application/banner_providers.dart';
import '../../amol/admin_amol_tab.dart';
import '../application/admin_providers.dart';
import 'admin_subscription_tab.dart';
import '../domain/admin.dart';

/// অ্যাপের মালিকের নিয়ন্ত্রণ পাতা: সারসংক্ষেপ, ব্যানার, নোটিশ, সাপোর্ট, গ্রাহক।
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('অ্যাডমিন'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'সারসংক্ষেপ'),
              Tab(text: 'সাবস্ক্রিপশন'),
              Tab(text: 'ব্যানার'),
              Tab(text: 'নোটিশ'),
              Tab(text: 'আমল'),
              Tab(text: 'সাপোর্ট'),
              Tab(text: 'গ্রাহক'),
            ],
          ),
        ),
        body: const TabBarView(children: [
          _OverviewTab(),
          AdminSubscriptionTab(),
          _BannersTab(),
          _NoticesTab(),
          AdminAmolTab(),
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
              ('সাবস্ক্রাইবার (চালু)', d.paid, Icons.workspace_premium_outlined),
              ('যাচাইয়ের অপেক্ষায় পেমেন্ট', d.pendingPayments, Icons.payments_outlined),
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

String _pushMessage(PushResult r) {
  if (r.pushFailed) return 'ইনবক্সে গেছে, কিন্তু ফোনে পাঠানো যায়নি';
  if (!r.pushed) return 'ইনবক্সে পাঠানো হয়েছে';
  if (r.devices == 0) return 'ইনবক্সে গেছে, কিন্তু কোনো ফোন এখনো নিবন্ধিত নয়';
  if (r.sent == 0) return 'ইনবক্সে গেছে, কিন্তু ফোনে পৌঁছায়নি';
  return 'ইনবক্সে গেছে, ${toBanglaDigits('${r.sent}')}টি ফোনে পাঠানো হয়েছে'
      '${r.failed > 0 ? ' (${toBanglaDigits('${r.failed}')}টি ব্যর্থ)' : ''}';
}

/// নোটিফিকেশন লিখে পাঠানোর ডায়ালগ। [target] না থাকলে সব গ্রাহককে যায়।
Future<void> sendNotificationFlow(BuildContext context, WidgetRef ref,
    {AdminUser? target}) async {
  final title = TextEditingController();
  final body = TextEditingController();
  var push = true;
  String? err;
  final who = target == null
      ? 'সব গ্রাহক'
      : (target.fullName ?? target.email ?? 'গ্রাহক');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(target == null ? 'সবাইকে নোটিফিকেশন' : '$who-কে নোটিফিকেশন'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: title,
              maxLength: 120,
              decoration: InputDecoration(labelText: 'শিরোনাম', errorText: err),
            ),
            TextField(
              controller: body,
              maxLength: 1000,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'বিস্তারিত (ঐচ্ছিক)'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('ফোনের নোটিফিকেশনেও পাঠান'),
              subtitle: const Text('অ্যাপ বন্ধ থাকলেও ফোনে আসবে'),
              value: push,
              onChanged: (v) => setS(() => push = v),
            ),
            Text(
                target == null
                    ? 'পাঠালে সব গ্রাহকের ইনবক্সে যাবে।'
                    : 'পাঠালে শুধু এই গ্রাহকের ইনবক্সে যাবে।',
                style: const TextStyle(color: AppColors.secondaryText)),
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
            child: Text(target == null ? 'সবাইকে পাঠান' : 'পাঠান'),
          ),
        ],
      ),
    ),
  );
  final t = title.text;
  final b = body.text;
  if (ok != true) return;
  try {
    final r = await ref.read(adminRepositoryProvider).sendNotification(
        userId: target?.id, title: t.trim(), body: b.trim(), push: push);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_pushMessage(r))));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('পাঠানো যায়নি। আবার চেষ্টা করুন।')));
    }
  }
}

class _NoticesTab extends ConsumerWidget {
  const _NoticesTab();

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await sendNotificationFlow(context, ref, target: null);
    ref.invalidate(adminNoticesProvider);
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

  Future<void> _choose(BuildContext context, WidgetRef ref, AdminUser u) async {
    final pick = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(u.fullName ?? u.email ?? 'গ্রাহক',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('নোটিফিকেশন পাঠান'),
            onTap: () => Navigator.pop(ctx, 'notify'),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: const Text('সাবস্ক্রিপশন দিন'),
            onTap: () => Navigator.pop(ctx, 'grant'),
          ),
        ]),
      ),
    );
    if (!context.mounted || pick == null) return;
    if (pick == 'notify') {
      await sendNotificationFlow(context, ref, target: u);
    } else {
      await _grant(context, ref, u);
    }
  }

  Future<void> _grant(BuildContext context, WidgetRef ref, AdminUser u) async {
    final c = TextEditingController(text: '1');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${u.fullName ?? u.email ?? 'গ্রাহক'}-কে সাবস্ক্রিপশন দিন'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              labelText: 'কত মাস (বিনামূল্যে)', helperText: 'আগের মেয়াদ থাকলে তার সাথে জোড়া লাগবে'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('দিন')),
        ],
      ),
    );
    final months = int.tryParse(normalizeDigits(c.text));
    if (ok != true || !context.mounted) return;
    if (months == null || months < 1 || months > 36) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('মাস ১ থেকে ৩৬-এর মধ্যে দিন')));
      return;
    }
    try {
      await ref.read(adminSubscriptionRepositoryProvider).grant(u.id, months);
      ref.invalidate(adminUsersProvider);
      ref.invalidate(adminOverviewProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('সাবস্ক্রিপশন দেওয়া হয়েছে')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('দেওয়া যায়নি। আবার চেষ্টা করুন।')));
      }
    }
  }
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
                      onTap: () => _choose(context, ref, u),
                      title: Text(u.fullName ?? u.email ?? 'নামহীন',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${u.businessName ?? 'ব্যবসা খোলেনি'}\n'
                          '${u.phone ?? ''} · ${u.email ?? ''}\n'
                          'যোগ: ${formatDateTimeBn(u.joinedAt)}'
                          '${u.subscriptionExpiresAt == null ? '' : '\nসাবস্ক্রিপশন: ${formatDateTimeBn(u.subscriptionExpiresAt!)}${u.subscribed ? '' : ' (শেষ)'}'}'),
                      isThreeLine: true,
                      trailing: u.subscribed
                          ? const Icon(Icons.workspace_premium, color: AppColors.primary)
                          : Icon(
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

class _BannersTab extends ConsumerWidget {
  const _BannersTab();

  void _snack(BuildContext context, String m) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final bytes = await ref.read(bannerImagePickerProvider)();
    if (bytes == null) return;
    if (bytes.length > 2500000) {
      _snack(context, 'ছবিটা অনেক বড় (২.৫ MB-র বেশি)। ছোট ছবি বেছে নিন।');
      return;
    }
    if (!context.mounted) return;
    final link = TextEditingController();
    final title = TextEditingController();
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('নতুন ব্যানার'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 8 / 3,
                  child: Image.memory(bytes, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: title,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'নাম (ঐচ্ছিক, নিজের জন্য)'),
              ),
              TextField(
                controller: link,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                    labelText: 'চাপলে খুলবে এমন লিংক (ঐচ্ছিক)',
                    hintText: 'https://...',
                    errorText: err),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল')),
            FilledButton(
              onPressed: () {
                final l = link.text.trim();
                if (l.isNotEmpty && !RegExp(r'^https://\S+$').hasMatch(l)) {
                  setS(() => err = 'লিংক https:// দিয়ে শুরু হতে হবে');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('যোগ করুন'),
            ),
          ],
        ),
      ),
    );
    final t = title.text.trim();
    final l = link.text.trim();
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).addBanner(Uint8List.fromList(bytes),
          title: t.isEmpty ? null : t, link: l.isEmpty ? null : l);
      ref.invalidate(adminBannersProvider);
      ref.invalidate(activeBannersProvider);
      _snack(context, 'ব্যানার যোগ হয়েছে');
    } catch (_) {
      _snack(context, 'যোগ করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।');
    }
  }

  Future<void> _run(BuildContext context, WidgetRef ref,
      Future<void> Function(AdminRepository) job) async {
    try {
      await job(ref.read(adminRepositoryProvider));
      ref.invalidate(adminBannersProvider);
      ref.invalidate(activeBannersProvider);
    } catch (_) {
      _snack(context, 'কাজটি করা যায়নি। আবার চেষ্টা করুন।');
    }
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, AdminBanner b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ব্যানার মুছবেন?'),
        content: const Text('মুছলে সব গ্রাহকের অ্যাপ থেকে সরে যাবে।'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('হ্যাঁ, মুছুন')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, ref, (r) => r.deleteBanner(b.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminBannersProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('নতুন ব্যানার'),
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => _loadError(() => ref.invalidate(adminBannersProvider)),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            const Text(
                'ছবির প্রস্তাবিত মাপ ১২০০×৪৫০ (আড়াআড়ি)। সর্বোচ্চ ৮টি চালু ব্যানার ঘুরে ঘুরে দেখা যাবে। কোনো চালু ব্যানার না থাকলে হোমে নোটিশ দেখা যাবে।',
                style: TextStyle(color: AppColors.secondaryText)),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('এখনো কোনো ব্যানার নেই')),
              ),
            for (var i = 0; i < items.length; i++)
              Card(
                color: AppColors.card,
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  AspectRatio(
                    aspectRatio: 8 / 3,
                    child: Image.network(items[i].imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(
                            color: AppColors.primarySoft,
                            child: Center(
                                child: Icon(Icons.image_not_supported_outlined)))),
                  ),
                  ListTile(
                    title: Text(items[i].title ?? 'ব্যানার ${_n(i + 1)}'),
                    subtitle: items[i].linkUrl == null
                        ? null
                        : Text(items[i].linkUrl!,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Switch(
                      value: items[i].active,
                      onChanged: (v) => _run(
                          context, ref, (r) => r.setBannerActive(items[i].id, v)),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'উপরে',
                        icon: const Icon(Icons.arrow_upward),
                        onPressed: i == 0
                            ? null
                            : () => _run(context, ref,
                                (r) => r.moveBanner(items[i].id, up: true)),
                      ),
                      IconButton(
                        tooltip: 'নিচে',
                        icon: const Icon(Icons.arrow_downward),
                        onPressed: i == items.length - 1
                            ? null
                            : () => _run(context, ref,
                                (r) => r.moveBanner(items[i].id, up: false)),
                      ),
                      IconButton(
                        tooltip: 'মুছুন',
                        icon: const Icon(Icons.delete_outline,
                            color: AppColors.warning),
                        onPressed: () => _delete(context, ref, items[i]),
                      ),
                    ],
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
