import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/presentation/subscription_screen.dart';
import '../application/auto_backup.dart';
import '../application/backup_providers.dart';
import '../domain/backup.dart';

/// ডেটা ব্যাকআপ (ক্লাউডে জমা) ও নতুন ফোনে পুনরুদ্ধার।
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  String? _message;
  bool _isError = false;

  String _size(int bytes) => bytes < 1024 * 1024
      ? toBanglaDigits('${(bytes / 1024).toStringAsFixed(1)} KB')
      : toBanglaDigits('${(bytes / 1024 / 1024).toStringAsFixed(2)} MB');

  String _errText(Object e) {
    if (e is AppException) return e.message;
    if (e is SocketException) {
      return 'ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।';
    }
    if (e is PostgrestException && e.code == '42501') {
      return 'ক্লাউড ব্যাকআপ নিতে সাবস্ক্রিপশন লাগবে। আরও → সাবস্ক্রিপশন দেখুন।';
    }
    if (e is PostgrestException) {
      return 'সার্ভারে সমস্যা হয়েছে (${e.code ?? '-'})। সাপোর্টে জানান।';
    }
    return 'কাজটি করা যায়নি। আবার চেষ্টা করুন। সমস্যা থাকলে সাপোর্টে জানান।';
  }

  Future<bool> _confirm(String title, String body, String yes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<String> Function() job) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final msg = await job();
      if (mounted) {
        setState(() {
          _message = msg;
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = _errText(e);
          _isError = true;
        });
      }
    } finally {
      ref.invalidate(cloudBackupInfoProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup(BackupInfo? info) async {
    final sub = ref.read(subscriptionStatusProvider).valueOrNull;
    if (sub != null && !sub.canUsePaid) {
      final go = await _confirm(
        'পেইড সুবিধা',
        'নতুন ব্যাকআপ নেওয়া সাবস্ক্রিপশনের সুবিধা। আগের ব্যাকআপ থেকে ফিরিয়ে আনা সবসময় চলবে।',
        'সাবস্ক্রিপশন দেখুন',
      );
      if (go && mounted) {
        await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
        ref.invalidate(subscriptionStatusProvider);
      }
      return;
    }
    final ok = await _confirm(
      'ব্যাকআপ নেবেন?',
      info == null
          ? 'আপনার সব হিসাব নিরাপদে ক্লাউডে জমা হবে।'
          : 'আগের ব্যাকআপ (${formatDateTimeBn(info.createdAt)}) বদলে নতুনটা জমা হবে।',
      'হ্যাঁ, ব্যাকআপ নিন',
    );
    if (!ok) return;
    await _run(() async {
      final n = await ref.read(backupServiceProvider).backupNow();
      return 'ব্যাকআপ সম্পন্ন। ${toBanglaDigits('$n')}টি হিসাব জমা হয়েছে।';
    });
  }

  Future<void> _restore(BackupInfo info) async {
    final ok = await _confirm(
      'ব্যাকআপ থেকে ফিরিয়ে আনবেন?',
      'এই ফোনের এখনকার সব হিসাব মুছে ${formatDateTimeBn(info.createdAt)}-এর ব্যাকআপের হিসাব বসবে। '
          'এখনকার হিসাব নতুন হলে আগে "এখনই ব্যাকআপ নিন" চাপুন।',
      'হ্যাঁ, ফিরিয়ে আনুন',
    );
    if (!ok) return;
    await _run(() async {
      final n = await ref.read(backupServiceProvider).restoreLatest();
      return 'ফিরিয়ে আনা হয়েছে। ${toBanglaDigits('$n')}টি হিসাব ফোনে এসেছে।';
    });
  }

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(cloudBackupInfoProvider);
    ref.watch(subscriptionStatusProvider); // আগেই আনা থাকুক, চাপলে দেরি না হয়
    return Scaffold(
      appBar: AppBar(title: const Text('ডেটা ব্যাকআপ ও পুনরুদ্ধার')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.card,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: info.when(
                loading: () => const Center(
                    child: Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator())),
                error: (e, _) => Text(
                    'ব্যাকআপের অবস্থা জানা যায়নি। ইন্টারনেট দেখুন।',
                    style: const TextStyle(color: AppColors.warning)),
                data: (i) => i == null
                    ? const Text('এখনো কোনো ব্যাকআপ নেওয়া হয়নি।',
                        style: TextStyle(fontWeight: FontWeight.w700))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('সর্বশেষ ব্যাকআপ',
                              style: TextStyle(
                                  color: AppColors.secondaryText)),
                          const SizedBox(height: 4),
                          Text(formatDateTimeBn(i.createdAt),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(
                              '${toBanglaDigits('${i.rowCount}')}টি হিসাব · ${_size(i.sizeBytes)}'),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_message!,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _isError ? AppColors.warning : AppColors.success)),
            ),
          FilledButton.icon(
            onPressed: _busy || info.isLoading
                ? null
                : () => _backup(info.valueOrNull),
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_upload_outlined),
            label: const Text('এখনই ব্যাকআপ নিন'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy || info.valueOrNull == null
                ? null
                : () => _restore(info.valueOrNull!),
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('ব্যাকআপ থেকে ফিরিয়ে আনুন'),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('অটো ব্যাকআপ (প্রতি ৪ ঘণ্টায়)'),
            subtitle: Text(
              AutoBackupPrefs.offlineSeen
                  ? 'ইন্টারনেট নেই। হিসাব ফোনে জমছে, নেট এলেই নিজে থেকে ব্যাকআপ হবে।'
                  : AutoBackupPrefs.lastOk == null
                      ? 'অ্যাপ খুললে ইন্টারনেট থাকলে নিজে থেকে ব্যাকআপ নেবে।'
                      : 'শেষ অটো ব্যাকআপ: ${formatDateTimeBn(AutoBackupPrefs.lastOk!)}',
            ),
            value: ref.watch(autoBackupEnabledProvider),
            onChanged: (v) {
              AutoBackupPrefs.enabled = v;
              ref.read(autoBackupEnabledProvider.notifier).state = v;
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'কীভাবে কাজ করে\n'
            '• ব্যাকআপ নিলে আপনার সব হিসাব আপনার অ্যাকাউন্টে নিরাপদে জমা থাকে; অন্য কেউ দেখতে পায় না।\n'
            '• ফোন হারালে বা বদলালে নতুন ফোনে একই ইমেইল-পাসওয়ার্ডে লগইন করে "ফিরিয়ে আনুন" চাপুন।\n'
            '• নতুন ব্যাকআপ আগেরটা বদলে দেয়।\n'
            '• অটো ব্যাকআপ চালু থাকলে প্রতি ৪ ঘণ্টায় একবার, অ্যাপ খোলা ও ইন্টারনেট থাকলে, নিজে থেকে নেয়। ইন্টারনেট ছাড়া করা এন্ট্রি নেট আসার পর নিজে থেকে ব্যাকআপ হয়। নতুন ফোনে কম হিসাব নিয়ে ভালো ব্যাকআপ ঢাকা পড়ে না।',
            style: TextStyle(color: AppColors.secondaryText, height: 1.5),
          ),
        ],
      ),
    );
  }
}
