import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';
import '../data/supabase_admin_repository.dart';
import '../domain/admin.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
    (ref) => SupabaseAdminRepository(Supabase.instance.client));

/// অ্যাডমিন না হলে বা যাচাই করা না গেলে false; সাধারণ ব্যবহারকারী কিছুই দেখে না।
final isAdminProvider = FutureProvider<bool>((ref) async {
  ref.watch(currentUserIdProvider);
  try {
    return await ref.watch(adminRepositoryProvider).isAdmin();
  } catch (_) {
    return false;
  }
});

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverview>(
    (ref) => ref.watch(adminRepositoryProvider).overview());
final adminUsersProvider = FutureProvider.autoDispose<List<AdminUser>>(
    (ref) => ref.watch(adminRepositoryProvider).users());
final adminSupportProvider = FutureProvider.autoDispose<List<AdminSupportItem>>(
    (ref) => ref.watch(adminRepositoryProvider).supportList());
final adminNoticesProvider = FutureProvider.autoDispose<List<AdminNotice>>(
    (ref) => ref.watch(adminRepositoryProvider).notices());
