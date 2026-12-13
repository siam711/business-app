import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'amol_data.dart';
import 'amol_providers.dart';
import 'amol_screen.dart';

class TodaysAmolCard extends ConsumerWidget {
  const TodaysAmolCard({super.key, this.now});
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = todaysAmolFrom(now ?? DateTime.now(), ref.watch(amolSectionsProvider));
    return GestureDetector(
      key: const Key('todaysAmol'),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const AmolScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(0, 4, 0, 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFDE8F1), Colors.white]),
          border: Border.all(color: AppColors.primarySoft),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            const Text('আজকের আমল',
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
            const Spacer(),
            Text(a.title.length > 22 ? '${a.title.substring(0, 22)}…' : a.title,
                style: const TextStyle(fontSize: 11.5, color: AppColors.secondaryText)),
          ]),
          const SizedBox(height: 8),
          if (a.arabic != null)
            Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: double.infinity,
                child: Text(a.arabic!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 19, height: 1.8)),
              ),
            ),
          const SizedBox(height: 4),
          Text(a.bangla ?? a.meaning,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, height: 1.5)),
          const SizedBox(height: 4),
          const Text('সব আমল দেখুন ›',
              style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
        ]),
      ),
    );
  }
}
