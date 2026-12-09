import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';
import '../data/business_cache.dart';
import '../data/supabase_business_repository.dart';
import '../domain/business.dart';
import '../domain/business_repository.dart';

final businessRepositoryProvider = Provider<BusinessRepository>(
  (ref) => SupabaseBusinessRepository(Supabase.instance.client),
);

/// লগইন করা ব্যবহারকারীর ব্যবসা। ব্যবহারকারী বদলালে নতুন করে আনে।
final myBusinessProvider = FutureProvider<Business?>((ref) async {
  final userId = ref.watch(currentUserIdProvider).valueOrNull;
  if (userId == null) return null;
  try {
    final b = await ref.watch(businessRepositoryProvider).fetchMine();
    if (b == null) {
      BusinessCache.clear();
    } else {
      BusinessCache.save(userId, b);
    }
    return b;
  } catch (_) {
    // ইন্টারনেট না থাকলে ফোনে রাখা তথ্য দিয়ে অ্যাপ খোলা হবে
    final cached = BusinessCache.load(userId);
    if (cached != null) return cached;
    rethrow;
  }
});
