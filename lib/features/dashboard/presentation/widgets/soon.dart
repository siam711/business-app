import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// যে ফিচার এখনো বানানো হয়নি: ফিকে, চাপা যায় না, "শীঘ্রই" লেখা থাকে।
/// ভুয়া সংখ্যা বা ভুয়া বোতাম দেখানো হয় না।
class Soon extends StatelessWidget {
  const Soon({super.key, required this.child, this.badge = true});
  final Widget child;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IgnorePointer(child: Opacity(opacity: 0.5, child: child)),
        if (badge)
          const Positioned(top: 6, right: 6, child: SoonBadge()),
      ],
    );
  }
}

class SoonBadge extends StatelessWidget {
  const SoonBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.secondaryText,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text('শীঘ্রই',
            style: TextStyle(color: Colors.white, fontSize: 10)),
      );
}

class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.title, required this.note});
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.hourglass_empty,
                    size: 48, color: AppColors.secondaryText),
                const SizedBox(height: 12),
                const SoonBadge(),
                const SizedBox(height: 12),
                Text(note,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.secondaryText)),
              ],
            ),
          ),
        ),
      );
}
