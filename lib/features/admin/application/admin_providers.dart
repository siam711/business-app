import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/application/auth_providers.dart';
import '../data/supabase_admin_repository.dart';
import '../data/supabase_admin_subscription_repository.dart';
import '../domain/admin_subscription.dart';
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

final adminBannersProvider = FutureProvider.autoDispose<List<AdminBanner>>(
    (ref) => ref.watch(adminRepositoryProvider).banners());

/// গ্যালারি থেকে ছবি বাছে (পরীক্ষায় নকল দেওয়া যায়)। বাছা না হলে null।
typedef ImagePick = Future<Uint8List?> Function();

final bannerImagePickerProvider = Provider<ImagePick>((ref) => () async {
      final f = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      return f?.readAsBytes();
    });

final adminSubscriptionRepositoryProvider = Provider<AdminSubscriptionRepository>(
    (ref) => SupabaseAdminSubscriptionRepository(Supabase.instance.client));
final adminPaymentsProvider = FutureProvider.autoDispose<List<AdminPayment>>(
    (ref) => ref.watch(adminSubscriptionRepositoryProvider).payments());
final adminPlansProvider = FutureProvider.autoDispose<List<AdminPlan>>(
    (ref) => ref.watch(adminSubscriptionRepositoryProvider).plans());
final adminSettingsProvider = FutureProvider.autoDispose<Map<String, String>>(
    (ref) => ref.watch(adminSubscriptionRepositoryProvider).settings());
