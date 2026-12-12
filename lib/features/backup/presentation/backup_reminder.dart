import 'package:flutter/material.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../application/auto_backup.dart';
import 'backup_screen.dart';

/// ৭ দিন বা বেশি ব্যাকআপ না হলে হোমে মনে করিয়ে দেয়।
class BackupReminderCard extends StatelessWidget {
  const BackupReminderCard({super.key, DateTime Function()? now}) : _now = now;
  final DateTime Function()? _now;

  @override
  Widget build(BuildContext context) {
    final days = AutoBackupPrefs.staleDays((_now ?? DateTime.now)());
    if (days == null) return const SizedBox.shrink();
    return Container(
      key: const Key('backupReminder'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        const Icon(Icons.warning_amber_rounded, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${toBanglaDigits('$days')} দিন ধরে ব্যাকআপ হয়নি',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            const Text('ফোন হারালে বা অ্যাপ মুছলে হিসাব চলে যেতে পারে।',
                style: TextStyle(fontSize: 12.5)),
          ]),
        ),
        TextButton(
          key: const Key('backupReminderBtn'),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const BackupScreen())),
          child: const Text('ব্যাকআপ নিন'),
        ),
      ]),
    );
  }
}
