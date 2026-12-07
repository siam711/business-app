import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/announcement_providers.dart';

/// অ্যাপের নিজস্ব নোটিশের তালিকা। খুললে সবগুলো "দেখা হয়েছে" ধরা হয়।
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  DateTime? _seenBefore; // খোলার সময়ের "দেখা" সীমা, নতুনগুলো চিহ্নিত রাখতে

  @override
  void initState() {
    super.initState();
    _seenBefore = ref.read(noticeSeenProvider);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(announcementsProvider);
    ref.listen(announcementsProvider, (_, next) {
      final list = next.valueOrNull;
      if (list == null || list.isEmpty) return;
      final newest = list
          .map((a) => a.createdAt)
          .whereType<DateTime>()
          .fold<DateTime?>(null, (m, d) => m == null || d.isAfter(m) ? d : m);
      if (newest != null) {
        ref.read(noticeSeenProvider.notifier).markSeen(newest);
      }
    });
    return Scaffold(
      appBar: AppBar(title: const Text('নোটিফিকেশন')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('লোড করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(announcementsProvider),
                child: const Text('আবার চেষ্টা'),
              ),
            ],
          ),
        ),
        data: (list) => list.isEmpty
            ? const Center(
                child: Text('কোনো নোটিফিকেশন নেই',
                    style: TextStyle(color: AppColors.secondaryText)))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final a in list)
                    Card(
                      color: AppColors.card,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Icon(
                          Icons.campaign_outlined,
                          color: a.createdAt != null &&
                                  (_seenBefore == null ||
                                      a.createdAt!.isAfter(_seenBefore!))
                              ? AppColors.primary
                              : AppColors.secondaryText,
                        ),
                        title: Text(a.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text([
                          if (a.body != null && a.body!.isNotEmpty) a.body!,
                          if (a.createdAt != null)
                            formatDateTimeBn(a.createdAt!),
                        ].join('\n')),
                        isThreeLine: a.body != null && a.body!.isNotEmpty,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
