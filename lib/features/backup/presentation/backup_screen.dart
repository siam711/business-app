import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../application/auto_backup.dart';
import '../application/data_export.dart';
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
      ref.invalidate(cloudBackupListProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup(BackupInfo? info) async {
    final ok = await _confirm(
      'ব্যাকআপ নেবেন?',
      info == null
          ? 'আপনার সব হিসাব নিরাপদে ক্লাউডে জমা হবে।'
          : 'নতুন ব্যাকআপ জমা হবে। শেষ ৩টি ব্যাকআপ ক্লাউডে থাকে, তাই আগেরটা মুছে যাবে না।',
      'হ্যাঁ, ব্যাকআপ নিন',
    );
    if (!ok) return;
    await _run(() async {
      final n = await ref.read(backupServiceProvider).backupNow();
      return 'ব্যাকআপ সম্পন্ন। ${toBanglaDigits('$n')}টি হিসাব জমা হয়েছে।';
    });
  }

  Future<void> _export() async {
    final biz = ref.read(myBusinessProvider).valueOrNull;
    if (biz == null) return;
    await _run(() async {
      await shareExport(ref.read(databaseProvider), biz.id);
      return 'কপি তৈরি হয়েছে। Drive, WhatsApp বা ফাইলে রেখে দিন।';
    });
  }

  Future<void> _restore() async {
    List<BackupInfo> versions;
    try {
      versions = await ref.read(cloudBackupListProvider.future);
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = _errText(e);
          _isError = true;
        });
      }
      return;
    }
    if (!mounted) return;
    if (versions.isEmpty) {
      setState(() {
        _message = 'ক্লাউডে কোনো ব্যাকআপ পাওয়া যায়নি।';
        _isError = true;
      });
      return;
    }
    final picked = await showModalBottomSheet<BackupInfo>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('কোন ব্যাকআপ ফিরিয়ে আনবেন?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('শেষ ৩টি ব্যাকআপ রাখা আছে। সাধারণত সবচেয়ে নতুনটাই নিন।',
                style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
            const SizedBox(height: 8),
            for (var i = 0; i < versions.length; i++)
              Card(
                color: AppColors.card,
                child: ListTile(
                  key: Key('version_$i'),
                  leading: const Icon(Icons.history, color: AppColors.primary),
                  title: Text(formatDateTimeBn(versions[i].createdAt)),
                  subtitle: Text(
                      '${toBanglaDigits('${versions[i].rowCount}')}টি হিসাব · ${_size(versions[i].sizeBytes)}'
                      '${i == 0 ? ' · সবচেয়ে নতুন' : ''}'),
                  onTap: () => Navigator.pop(ctx, versions[i]),
                ),
              ),
          ]),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final ok = await _confirm(
      'ব্যাকআপ থেকে ফিরিয়ে আনবেন?',
      'এই ফোনের এখনকার সব হিসাব মুছে ${formatDateTimeBn(picked.createdAt)}-এর ব্যাকআপের হিসাব বসবে। '
          'এখনকার হিসাব নতুন হলে আগে "এখনই ব্যাকআপ নিন" চাপুন।',
      'হ্যাঁ, ফিরিয়ে আনুন',
    );
    if (!ok) return;
    await _run(() async {
      final n = await ref.read(backupServiceProvider).restoreLatest(id: picked.id);
      return 'ফিরিয়ে আনা হয়েছে। ${toBanglaDigits('$n')}টি হিসাব ফোনে এসেছে।';
    });
  }

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(cloudBackupInfoProvider);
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
            key: const Key('restoreBtn'),
            onPressed: _busy || info.valueOrNull == null ? null : _restore,
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('ব্যাকআপ থেকে ফিরিয়ে আনুন'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('exportBtn'),
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('হিসাবের কপি নামান (Excel-এ খোলা যায়)'),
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
            '• ক্লাউডে শেষ ৩টি ব্যাকআপ থাকে। কাস্টমারের ছবিও ব্যাকআপে যায়।\n'
            '• অ্যাপ আনইনস্টল করলে, "ডেটা মুছুন" দিলে বা ফোন রিসেট করলে ফোনের হিসাব চলে যায়। তার আগে ব্যাকআপ নিন।\n'
            '• অটো ব্যাকআপ চালু থাকলে প্রতি ৪ ঘণ্টায় একবার, অ্যাপ খোলা ও ইন্টারনেট থাকলে, নিজে থেকে নেয়। ইন্টারনেট ছাড়া করা এন্ট্রি নেট আসার পর নিজে থেকে ব্যাকআপ হয়। নতুন ফোনে কম হিসাব নিয়ে ভালো ব্যাকআপ ঢাকা পড়ে না।',
            style: TextStyle(color: AppColors.secondaryText, height: 1.5),
          ),
        ],
      ),
    );
  }
}
