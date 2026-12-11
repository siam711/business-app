import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../application/support_providers.dart';

/// আগে পাঠানো সব বার্তা ও সাপোর্টের উত্তর।
class SupportHistoryScreen extends ConsumerWidget {
  const SupportHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(mySupportRequestsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('হিস্ট্রি')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
