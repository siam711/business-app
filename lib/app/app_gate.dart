import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/application/auth_providers.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/business/application/business_providers.dart';
import '../features/business/presentation/business_setup_screen.dart';
import '../features/dashboard/presentation/dashboard_shell.dart';
import '../features/backup/application/auto_backup.dart';
import '../features/push/push_service.dart';

/// লগইন → ব্যবসা সেটআপ → হোম, এই ক্রমে পথ দেখায়।
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserIdProvider);
    if (user.isLoading) return const _Loading();
    if (user.valueOrNull == null) return const AuthScreen();

    final business = ref.watch(myBusinessProvider);
    return business.when(
      skipLoadingOnReload: true,
      loading: () => const _Loading(),
      error: (e, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$e', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(myBusinessesProvider),
                  child: const Text('আবার চেষ্টা করুন'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (b) =>
          b == null
          ? const BusinessSetupScreen()
          : PushRegistrar(child: AutoBackupRunner(child: DashboardShell(business: b))),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
