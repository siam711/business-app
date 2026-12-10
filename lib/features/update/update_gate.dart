import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'update_info.dart';

final updateCheckerProvider = Provider<UpdateChecker>((ref) => GithubUpdateChecker());
final currentBuildProvider = Provider<int>((ref) => kBuildNumber);

/// অ্যাপ খুললে একবার নতুন সংস্করণ আছে কি না দেখে, থাকলে আপডেটের কথা বলে।
class UpdateGate extends ConsumerStatefulWidget {
  const UpdateGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends ConsumerState<UpdateGate> with WidgetsBindingObserver {
  bool _dialogOpen = false;
  DateTime? _lastCheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// ব্যাকগ্রাউন্ড থেকে ফিরে এলেও (১০ মিনিটে একবার) নতুন সংস্করণ দেখে।
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final last = _lastCheck;
    if (last != null && DateTime.now().difference(last) < const Duration(minutes: 10)) {
      return;
    }
    _check();
  }

  Future<void> _check() async {
    if (_dialogOpen) return;
    _lastCheck = DateTime.now();
    final info = await ref
        .read(updateCheckerProvider)
        .newerThan(ref.read(currentBuildProvider));
    if (info == null || !mounted || _dialogOpen) return;
    _dialogOpen = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন আপডেট এসেছে'),
        content: const Text(
          'অ্যাপের নতুন সংস্করণ পাওয়া যাচ্ছে। আপডেট করলে নতুন সুবিধা ও সমাধান পাবেন। '
          'আপনার ডেটা মুছবে না।\n\n'
          'আপডেট চাপলে ফাইল নামবে; নামা শেষে ফাইলটি খুলে "ইনস্টল" চাপুন।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('পরে'),
          ),
          FilledButton(
            onPressed: () {
              launchUrl(Uri.parse(info.url), mode: LaunchMode.externalApplication);
              Navigator.pop(ctx);
            },
            child: const Text('এখনই আপডেট'),
          ),
        ],
      ),
    );
    _dialogOpen = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
