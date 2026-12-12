import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'pin_dialogs.dart';

/// নিরাপত্তা পিন সেট, বদল ও রিসেট করার পাতা।
class PinSettingsScreen extends ConsumerStatefulWidget {
  const PinSettingsScreen({super.key});
  @override
  ConsumerState<PinSettingsScreen> createState() => _PinSettingsScreenState();
}

class _PinSettingsScreenState extends ConsumerState<PinSettingsScreen> {
  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final has = ref.read(pinStoreProvider).hasPin;
    return Scaffold(
      appBar: AppBar(title: const Text('নিরাপত্তা পিন')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(has ? Icons.lock : Icons.lock_open, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    has ? 'আপনার পিন সেট করা আছে।' : 'এখনো পিন সেট করা নেই।',
                    key: const Key('pinStatus'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          const Text(
              'কাস্টমার বা সাপ্লায়ারকে তালিকা থেকে সরাতে এই ৪ সংখ্যার পিন লাগে। যাতে আপনার অনুমতি ছাড়া কেউ হিসাব মুছতে না পারে।',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13)),
          const SizedBox(height: 16),
          if (!has)
            FilledButton(
              key: const Key('pinSetBtn'),
              onPressed: () async {
                if (await showSetPinDialog(context, ref) == true && mounted) {
                  setState(() {});
                  _toast('পিন সেট হয়েছে।');
                }
              },
              child: const Text('পিন সেট করুন'),
            )
          else ...[
            OutlinedButton(
              key: const Key('pinChangeBtn'),
              onPressed: () async {
                if (await changePin(context, ref) && mounted) {
                  setState(() {});
                  _toast('পিন বদলানো হয়েছে।');
                }
              },
              child: const Text('পিন বদলান'),
            ),
            const SizedBox(height: 10),
            TextButton(
              key: const Key('pinResetBtn'),
              onPressed: () async {
                if (await resetPin(context, ref) && mounted) {
                  setState(() {});
                  _toast('নতুন পিন সেট হয়েছে।');
                }
              },
              child: const Text('পিন ভুলে গেছি (পাসওয়ার্ড দিয়ে রিসেট)',
                  style: TextStyle(color: AppColors.darkOrange)),
            ),
          ],
        ],
      ),
    );
  }
}
