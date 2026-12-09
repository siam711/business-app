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

class _UpdateGateState extends ConsumerState<UpdateGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final info = await ref
        .read(updateCheckerProvider)
        .newerThan(ref.read(currentBuildProvider));
    if (info == null || !mounted) return;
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
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
