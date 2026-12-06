import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launches = ref.watch(launchCountProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবসার খাতা')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'স্বাগতম',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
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
