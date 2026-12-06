import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';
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
  return ref.watch(businessRepositoryProvider).fetchMine();
});
