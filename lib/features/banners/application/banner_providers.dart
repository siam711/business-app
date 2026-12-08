import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_banner_repository.dart';
import '../domain/app_banner.dart';

final bannerRepositoryProvider = Provider<BannerRepository>(
    (ref) => SupabaseBannerRepository(Supabase.instance.client));

/// ব্যানার আনা না গেলে (নেট নেই ইত্যাদি) খালি তালিকা; হোম পাতা তখন আগের মতোই থাকে।
final activeBannersProvider = FutureProvider<List<AppBanner>>((ref) async {
  try {
    return await ref.watch(bannerRepositoryProvider).fetchActive();
  } catch (_) {
    return const [];
  }
});
