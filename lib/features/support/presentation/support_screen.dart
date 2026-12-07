import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/support_providers.dart';

/// সাপোর্টে বার্তা পাঠান; আগের বার্তা ও উত্তর নিচে দেখা যায়।
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final _ctrl = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'আপনার সমস্যা বা প্রশ্ন লিখুন');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(supportRepositoryProvider).send(text);
      _ctrl.clear();
      ref.invalidate(mySupportRequestsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('বার্তা পাঠানো হয়েছে')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'পাঠানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = ref.watch(mySupportRequestsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('সাপোর্ট')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('আপনার সমস্যা বা প্রশ্ন লিখে পাঠান। উত্তর এখানেই দেখতে পাবেন।',
              style: TextStyle(color: AppColors.secondaryText)),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText: 'এখানে লিখুন',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.warning)),
            ),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: Text(_sending ? 'পাঠানো হচ্ছে…' : 'পাঠান'),
          ),
          const SizedBox(height: 24),
          const Text('আগের বার্তা',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          mine.when(
            loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const Text('আগের বার্তা লোড করা যায়নি',
                style: TextStyle(color: AppColors.secondaryText)),
            data: (list) => list.isEmpty
                ? const Text('এখনো কোনো বার্তা পাঠাননি',
                    style: TextStyle(color: AppColors.secondaryText))
                : Column(
                    children: [
                      for (final r in list)
                        Card(
                          color: AppColors.card,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.message),
                                const SizedBox(height: 4),
                                Text(formatDateTimeBn(r.createdAt),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.secondaryText)),
                                const Divider(height: 20),
                                r.reply == null
                                    ? const Text('উত্তরের অপেক্ষায়',
                                        style: TextStyle(
                                            color: AppColors.secondaryText))
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text('সাপোর্টের উত্তর',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primary)),
                                          Text(r.reply!),
                                        ],
                                      ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
