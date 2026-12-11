import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/admin_providers.dart';
import '../domain/admin_subscription.dart';

void _snack(BuildContext c, String m) {
  if (c.mounted) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
  }
}

/// অ্যাডমিন: পেমেন্ট যাচাই, প্ল্যান ও মূল্য, পেমেন্ট নম্বর, পেওয়াল সুইচ।
class AdminSubscriptionTab extends ConsumerWidget {
  const AdminSubscriptionTab({super.key});

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() job,
      {String? done}) async {
    try {
      await job();
      ref.invalidate(adminPaymentsProvider);
      ref.invalidate(adminPlansProvider);
      ref.invalidate(adminSettingsProvider);
      ref.invalidate(adminOverviewProvider);
      ref.invalidate(adminUsersProvider);
      if (done != null) _snack(context, done);
    } catch (_) {
      _snack(context, 'কাজটি করা যায়নি। আবার চেষ্টা করুন।');
    }
  }

  Future<void> _approve(BuildContext context, WidgetRef ref, AdminPayment p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('অনুমোদন করবেন?'),
        content: Text(
            '${p.fullName ?? p.email ?? 'গ্রাহক'}-এর ${p.planName} (${formatTaka(p.amountPaisa)}) চালু হবে।\n\n'
            'আগে ${p.methodLabel} অ্যাপে দেখে নিন ${toBanglaDigits(p.senderNumber)} থেকে TrxID ${p.trxId} দিয়ে টাকা এসেছে কি না।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('হ্যাঁ, চালু করুন')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, ref,
        () => ref.read(adminSubscriptionRepositoryProvider).decide(p.id, approve: true),
        done: 'সাবস্ক্রিপশন চালু হয়েছে');
  }

  Future<void> _reject(BuildContext context, WidgetRef ref, AdminPayment p) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('বাতিল করবেন?'),
        content: TextField(
          controller: reason,
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'কারণ (গ্রাহক দেখবে)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('বাতিল করুন')),
        ],
      ),
    );
    final text = reason.text.trim();
    if (ok != true || !context.mounted) return;
    await _run(
        context,
        ref,
        () => ref
            .read(adminSubscriptionRepositoryProvider)
            .decide(p.id, approve: false, reason: text.isEmpty ? null : text),
        done: 'অনুরোধ বাতিল হয়েছে');
  }

  Future<void> _editPlan(BuildContext context, WidgetRef ref, AdminPlan? plan) async {
    final name = TextEditingController(text: plan?.name ?? '');
    final months = TextEditingController(text: plan == null ? '' : '${plan.months}');
    final price = TextEditingController(
        text: plan == null ? '' : (plan.pricePaisa / 100).toStringAsFixed(0));
    var active = plan?.active ?? true;
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(plan == null ? 'নতুন প্ল্যান' : 'প্ল্যান বদলান'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'নাম (যেমন ৩ মাস)')),
              TextField(controller: months, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'কত মাস')),
              TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: 'দাম (টাকা)', errorText: err)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('গ্রাহক দেখবে'),
                value: active,
                onChanged: (v) => setS(() => active = v),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () {
                final m = int.tryParse(normalizeDigits(months.text));
                final p = parseTakaToPaisa(price.text);
                if (name.text.trim().isEmpty || m == null || m < 1 || m > 36 || p == null) {
                  setS(() => err = 'নাম, মাস (১-৩৬) ও দাম ঠিকমতো দিন');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final m = int.parse(normalizeDigits(months.text));
    final p = parseTakaToPaisa(price.text)!;
    await _run(
        context,
        ref,
        () => ref.read(adminSubscriptionRepositoryProvider).savePlan(
            id: plan?.id,
            name: name.text.trim(),
            months: m,
            pricePaisa: p,
            active: active,
            sortOrder: plan?.sortOrder ?? 90),
        done: 'প্ল্যান সংরক্ষণ হয়েছে');
  }

  Future<void> _editSetting(BuildContext context, WidgetRef ref, String key,
      String title, String current, {TextInputType? type}) async {
    final c = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, keyboardType: type, maxLength: 300),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('সংরক্ষণ')),
        ],
      ),
    );
    final v = c.text.trim();
    if (ok != true || !context.mounted) return;
    await _run(context, ref, () => ref.read(adminSubscriptionRepositoryProvider).setSetting(key, v),
        done: 'সংরক্ষণ হয়েছে');
  }

  Future<void> _togglePaywall(BuildContext context, WidgetRef ref, bool on) async {
    if (on) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('পেওয়াল চালু করবেন?'),
          content: const Text(
              'চালু করলে সাবস্ক্রিপশন ছাড়া কেউ নতুন ক্লাউড ব্যাকআপ নিতে পারবে না (আগের ব্যাকআপ ফেরানো চলবে)। '
              'আগে নিশ্চিত হন বিকাশ/নগদের নম্বর বসানো আছে এবং প্ল্যান ঠিক আছে।'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('হ্যাঁ, চালু করুন')),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await _run(context, ref,
        () => ref.read(adminSubscriptionRepositoryProvider).setSetting('paywall_enforced', on ? 'true' : 'false'),
        done: on ? 'পেওয়াল চালু হয়েছে' : 'পেওয়াল বন্ধ হয়েছে');
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pays = ref.watch(adminPaymentsProvider);
    final plans = ref.watch(adminPlansProvider);
    final settings = ref.watch(adminSettingsProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('পেমেন্ট অনুরোধ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        pays.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => TextButton(
              onPressed: () => ref.invalidate(adminPaymentsProvider),
              child: const Text('লোড করা যায়নি। আবার চেষ্টা')),
          data: (list) => list.isEmpty
              ? const Text('কোনো অনুরোধ নেই', style: TextStyle(color: AppColors.secondaryText))
              : Column(children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                          'অপেক্ষায় ${toBanglaDigits('${list.where((p) => p.status == 'pending').length}')}'
                          ' · অনুমোদিত ${toBanglaDigits('${list.where((p) => p.status == 'approved').length}')}'
                          ' · বাতিল ${toBanglaDigits('${list.where((p) => p.status == 'rejected').length}')}',
                          key: const Key('paySummary'),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  for (final p in list)
                    Card(
                      color: p.pending ? AppColors.primarySoft : AppColors.card,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${p.fullName ?? 'নামহীন'} · ${p.phone ?? ''}',
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(p.email ?? ''),
                          const SizedBox(height: 4),
                          Text('${p.planName} · ${formatTaka(p.amountPaisa)}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          Text('${p.methodLabel} · ${toBanglaDigits(p.senderNumber)} · TrxID ${p.trxId}'),
                          Text(formatDateTimeBn(p.createdAt),
                              style: const TextStyle(color: AppColors.secondaryText)),
                          if (!p.pending)
                            Text(
                                p.status == 'approved'
                                    ? 'অনুমোদিত'
                                    : 'বাতিল${p.rejectReason == null ? '' : ': ${p.rejectReason}'}',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: p.status == 'approved' ? AppColors.success : AppColors.warning)),
                          if (p.pending)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(children: [
                                Expanded(
                                    child: FilledButton(
                                        onPressed: () => _approve(context, ref, p),
                                        child: const Text('অনুমোদন'))),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: OutlinedButton(
                                        onPressed: () => _reject(context, ref, p),
                                        child: const Text('বাতিল'))),
                              ]),
                            ),
                        ]),
                      ),
                    ),
                ]),
        ),
        _title('প্ল্যান ও মূল্য'),
        plans.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Text('প্ল্যান আনা যায়নি'),
          data: (list) => Column(children: [
            for (final p in list)
              Card(
                color: AppColors.card,
                child: ListTile(
                  onTap: () => _editPlan(context, ref, p),
                  title: Text('${p.name} · ${formatTaka(p.pricePaisa)}'),
                  subtitle: Text('${toBanglaDigits('${p.months}')} মাস${p.active ? '' : ' · গ্রাহক দেখছে না'}'),
                  trailing: const Icon(Icons.edit_outlined),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                  onPressed: () => _editPlan(context, ref, null),
                  icon: const Icon(Icons.add),
                  label: const Text('নতুন প্ল্যান')),
            ),
          ]),
        ),
        _title('পেমেন্ট নম্বর ও পেওয়াল'),
        settings.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Text('সেটিংস আনা যায়নি'),
          data: (s) => Column(children: [
            for (final e in [
              ('bkash_number', 'বিকাশ নম্বর (যে নম্বরে টাকা নেবেন)'),
              ('nagad_number', 'নগদ নম্বর'),
              ('support_phone', 'হেল্পলাইন নম্বর (সাপোর্ট পাতায় দেখাবে)'),
              ('payment_note', 'গ্রাহকের জন্য অতিরিক্ত নির্দেশ (ঐচ্ছিক)'),
            ])
              Card(
                color: AppColors.card,
                child: ListTile(
                  onTap: () => _editSetting(context, ref, e.$1, e.$2, s[e.$1] ?? '',
                      type: e.$1 == 'payment_note' ? null : TextInputType.phone),
                  title: Text(e.$2),
                  subtitle: Text((s[e.$1] ?? '').isEmpty ? 'দেওয়া হয়নি' : s[e.$1]!),
                  trailing: const Icon(Icons.edit_outlined),
                ),
              ),
            Card(
              color: AppColors.card,
              child: SwitchListTile(
                title: const Text('পেওয়াল চালু'),
                subtitle: const Text(
                    'চালু: সাবস্ক্রিপশন ছাড়া নতুন ক্লাউড ব্যাকআপ নেওয়া যাবে না। বন্ধ: সবাই সব সুবিধা পাবে।'),
                value: s['paywall_enforced'] == 'true',
                onChanged: (v) => _togglePaywall(context, ref, v),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

String normalizeDigits(String input) {
  var s = input.trim();
  const bn = '০১২৩৪৫৬৭৮৯';
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(bn[i], '$i');
  }
  return s;
}
