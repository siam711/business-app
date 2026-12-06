import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_providers.dart';
import '../../business/domain/business.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.business});

  final Business business;

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লগআউট'),
        content: const Text('আপনি কি লগআউট করতে চান?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authRepositoryProvider).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launches = ref.watch(launchCountProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(business.name),
        actions: [
          IconButton(
            tooltip: 'লগআউট',
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'স্বাগতম',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${business.ownerName} · ${business.type.label}',
            style: const TextStyle(color: AppColors.secondaryText),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.card,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: launches.when(
                loading: () => const Text('ফোনের ডেটাবেজ চালু হচ্ছে…'),
                error: (_, __) => const Text(
                  'ডেটাবেজ চালু করা যায়নি।',
                  style: TextStyle(color: AppColors.warning),
                ),
                data: (count) => Text(
                  'ডেটাবেজ ঠিক আছে। অ্যাপ খোলা হয়েছে '
                  '${toBanglaDigits('$count')} বার।',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
