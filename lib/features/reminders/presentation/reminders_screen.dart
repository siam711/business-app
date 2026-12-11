import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../business/application/business_providers.dart';
import '../../parties/application/party_providers.dart';
import '../../parties/domain/party.dart';
import '../application/reminder_providers.dart';
import '../domain/reminder_message.dart';
import '../domain/txn_sms.dart';

/// যাদের কাছে টাকা পাওনা তাদের তাগাদার বার্তা তৈরি করে SMS/WhatsApp অ্যাপ খুলে দেয়।
/// পাঠানো হয় আপনার নিজের ফোন থেকে, "পাঠান" বোতাম আপনাকেই চাপতে হবে।
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parties = ref.watch(partiesProvider(PartyKind.customer));
    final bizName = ref.watch(myBusinessProvider).valueOrNull?.name ?? 'আমাদের দোকান';
    return Scaffold(
      appBar: AppBar(title: const Text('তাগাদা পাঠাই')),
      body: Column(children: [
        SwitchListTile(
          title: const Text('লেনদেনের পর কাস্টমারকে SMS-এর অপশন দেখাও'),
          subtitle: const Text(
              'বিক্রি বা টাকা পাওয়ার পর "কাস্টমারকে SMS" বোতাম আসবে। SMS যাবে আপনার ফোনের মেসেজ অ্যাপ থেকে, "পাঠান" আপনি চাপবেন। SIM-এর খরচ লাগতে পারে।'),
          value: ref.watch(smsPromptEnabledProvider),
          onChanged: (v) {
            SmsPrefs.enabled = v;
            ref.read(smsPromptEnabledProvider.notifier).state = v;
          },
        ),
        const Divider(height: 1),
        Expanded(child: parties.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('লোড করা যায়নি')),
        data: (all) {
          final due = all.where((p) => p.balancePaisa > 0).toList()
            ..sort((a, b) => b.balancePaisa.compareTo(a.balancePaisa));
          if (due.isEmpty) {
            return const Center(
              child: Text('কারো কাছে বাকি পাওনা নেই',
                  style: TextStyle(color: AppColors.secondaryText)),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                  'নাম চাপলে বার্তা দেখে বদলাতে পারবেন, তারপর SMS বা WhatsApp-এ পাঠাবেন।',
                  style: TextStyle(color: AppColors.secondaryText)),
              const SizedBox(height: 12),
              for (final p in due)
                Card(
                  color: AppColors.card,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(p.name),
                    subtitle: Text(p.phone == null || p.phone!.isEmpty
                        ? 'ফোন নম্বর নেই'
                        : p.phone!),
                    trailing: Text(formatTaka(p.balancePaisa),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => ReminderSheet(party: p, businessName: bizName),
                    ),
                  ),
                ),
            ],
          );
        },
      )),
      ]),
    );
  }
}

class ReminderSheet extends ConsumerStatefulWidget {
  const ReminderSheet({super.key, required this.party, required this.businessName});
  final Party party;
  final String businessName;

  @override
  ConsumerState<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<ReminderSheet> {
  late final TextEditingController _msg;
  String? _error;

  @override
  void initState() {
    super.initState();
    _msg = TextEditingController(
        text: reminderMessage(
            partyName: widget.party.name,
            businessName: widget.businessName,
            duePaisa: widget.party.balancePaisa));
  }

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    final ok = await ref.read(urlOpenerProvider)(uri);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() =>
          _error = 'অ্যাপ খোলা যায়নি। বার্তাটি কপি করে নিজে পাঠান।');
    }
  }

  @override
  Widget build(BuildContext context) {
    final intl = normalizeBdPhone(widget.party.phone);
    final text = _msg.text;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.party.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: _msg,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          if (intl == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('সঠিক মোবাইল নম্বর নেই, তাই শুধু কপি করা যাবে।',
                  style: TextStyle(color: AppColors.warning)),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child:
                  Text(_error!, style: const TextStyle(color: AppColors.warning)),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: intl == null || text.trim().isEmpty
                      ? null
                      : () => _open(smsUri(intl, text.trim())),
                  child: const Text('SMS'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: intl == null || text.trim().isEmpty
                      ? null
                      : () => _open(whatsappUri(intl, text.trim())),
                  child: const Text('WhatsApp'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text.trim()));
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('বার্তা কপি হয়েছে')));
                  },
                  child: const Text('কপি'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
