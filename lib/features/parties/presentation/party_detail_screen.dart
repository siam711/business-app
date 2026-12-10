import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../business/application/business_providers.dart';
import '../../reminders/application/reminder_providers.dart';
import '../../reminders/domain/reminder_message.dart';
import '../../reminders/domain/txn_sms.dart';
import '../application/party_providers.dart';
import '../domain/party.dart';
import 'party_amount_dialog.dart';
import 'party_form_screen.dart';

class PartyDetailScreen extends ConsumerWidget {
  const PartyDetailScreen({super.key, required this.partyId});
  final String partyId;

  void _toast(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _run(BuildContext c, Future<void> Function() job) async {
    try {
      await job();
    } on AppException catch (e) {
      if (c.mounted) _toast(c, e.message);
    }
  }

  Future<void> _pay(BuildContext c, WidgetRef ref, Party p) async {
    final isCustomer = p.kind == PartyKind.customer;
    final r = await askPartyAmount(
      c,
      title: isCustomer ? 'টাকা পেলাম' : 'টাকা দিলাম',
      hint: 'বর্তমান ${p.kind.balanceLabel}: ${formatTaka(p.balancePaisa)}',
      textLabel: 'নোট (ঐচ্ছিক)',
      textRequired: false,
    );
    if (r == null || !c.mounted) return;
    final messenger = ScaffoldMessenger.of(c);
    final opener = ref.read(urlOpenerProvider);
    final smsOn = ref.read(smsPromptEnabledProvider);
    final bizName = ref.read(myBusinessProvider).valueOrNull?.name ?? 'আমাদের দোকান';
    await _run(c, () async {
      await ref
          .read(partyRepositoryProvider)
          .recordPayment(p.id, amountPaisa: r.paisa, note: r.text);
      if (isCustomer && smsOn && normalizeBdPhone(p.phone) != null) {
        offerCustomerSms(
          messenger: messenger,
          open: opener,
          enabled: smsOn,
          phone: p.phone,
          message: paymentSms(
            name: p.name,
            business: bizName,
            amountPaisa: r.paisa,
            balanceAfterPaisa: p.balancePaisa - r.paisa,
          ),
        );
      } else if (c.mounted) {
        _toast(c, 'সংরক্ষণ হয়েছে');
      }
    });
  }

  Future<void> _adjust(BuildContext c, WidgetRef ref, Party p) async {
    final r = await askPartyAmount(
      c,
      title: 'সমন্বয়',
      hint: 'ভুল সংশোধনের জন্য। পুরোনো লেনদেন মোছা হয় না, নতুন সমন্বয় যোগ হয়।',
      textLabel: 'কারণ (আবশ্যক)',
      textRequired: true,
      askDirection: true,
    );
    if (r == null || !c.mounted) return;
    await _run(c, () async {
      await ref.read(partyRepositoryProvider).adjust(p.id,
          deltaPaisa: r.increase ? r.paisa : -r.paisa, reason: r.text);
      if (c.mounted) _toast(c, 'সমন্বয় সংরক্ষণ হয়েছে');
    });
  }

  Future<void> _archive(BuildContext c, WidgetRef ref, Party p) async {
    final ok = await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: const Text('তালিকা থেকে সরাবেন?'),
        content: Text('${p.name} তালিকা থেকে সরে যাবে। পুরোনো হিসাব থাকবে।'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('হ্যাঁ, সরান')),
        ],
      ),
    );
    if (ok != true || !c.mounted) return;
    try {
      await ref.read(partyRepositoryProvider).archive(p.id);
      if (c.mounted) Navigator.of(c).pop();
    } on AppException catch (e) {
      if (c.mounted) _toast(c, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(partyProvider(partyId));
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final entries = ref.watch(partyEntriesProvider(partyId)).valueOrNull ?? [];
    final isCustomer = p.kind == PartyKind.customer;
    final owed = p.balancePaisa > 0;
    final color = p.balancePaisa == 0
        ? AppColors.text
        : (isCustomer ? AppColors.success : AppColors.warning);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            tooltip: 'তথ্য বদলান',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PartyFormScreen(kind: p.kind, party: p))),
          ),
          IconButton(
            tooltip: 'তালিকা থেকে সরান',
            icon: const Icon(Icons.archive_outlined),
            onPressed: () => _archive(context, ref, p),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.card,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    owed
                        ? 'বাকি ${p.kind.balanceLabel}'
                        : p.balancePaisa < 0
                            ? 'অগ্রিম জমা'
                            : 'কোনো বাকি নেই',
                    style: const TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(formatTaka(p.balancePaisa.abs()),
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: color)),
                  if (p.phone != null) ...[
                    const SizedBox(height: 8),
                    Text('মোবাইল: ${toBanglaDigits(p.phone!)}'),
                  ],
                  if (p.address != null) Text('ঠিকানা: ${p.address}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: owed ? () => _pay(context, ref, p) : null,
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(isCustomer ? 'টাকা পেলাম' : 'টাকা দিলাম'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _adjust(context, ref, p),
                icon: const Icon(Icons.tune),
                label: const Text('সমন্বয়'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('লেনদেনের ইতিহাস',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const Text('এখনো কোনো লেনদেন নেই।',
                style: TextStyle(color: AppColors.secondaryText)),
          for (final e in entries)
            Card(
              color: AppColors.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(e.kind.label),
                subtitle: Text([
                  formatDateTimeBn(e.createdAt),
                  if (e.note != null) e.note!,
                ].join('\n')),
                isThreeLine: e.note != null,
                trailing: Text(
                  '${e.deltaPaisa > 0 ? '+' : '-'}${formatTaka(e.deltaPaisa.abs())}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: e.deltaPaisa > 0
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
