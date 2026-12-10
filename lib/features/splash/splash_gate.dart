import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';

/// স্প্ল্যাশ কতক্ষণ দেখাবে। শূন্য মানে একেবারেই দেখাবে না (টেস্টে ব্যবহার)।
final splashDurationProvider =
    Provider<Duration>((ref) => const Duration(milliseconds: 1800));

/// অ্যাপ খুললে প্রথমে লোগো, নাম ও "সহজ ও নিরাপদ" ব্যাজ দেখায়, তারপর আসল পাতা।
class SplashGate extends ConsumerStatefulWidget {
  const SplashGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<SplashGate> {
  Timer? _timer;
  late bool _showing;

  @override
  void initState() {
    super.initState();
    final d = ref.read(splashDurationProvider);
    _showing = d > Duration.zero;
    if (_showing) {
      _timer = Timer(d, () {
        if (mounted) setState(() => _showing = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _showing ? const SplashView() : widget.child;
}

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Spacer(flex: 5),
            Image.asset('assets/images/logo.png', width: 130, height: 130),
            const SizedBox(height: 14),
            const Text(
              'Khatazo',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'দোকানের হিসাব এখন ফোনে',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText, fontSize: 15),
            ),
            const Spacer(flex: 5),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_user, color: Colors.white, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'সহজ ও নিরাপদ',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
          ],
          ),
        ),
      ),
    );
  }
}
