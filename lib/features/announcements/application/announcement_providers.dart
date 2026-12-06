import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_announcement_repository.dart';
import '../domain/announcement.dart';

final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => SupabaseAnnouncementRepository(Supabase.instance.client),
);

/// অফলাইন বা ত্রুটি হলে নোটিশ দেখানো হয় না; অ্যাপ স্বাভাবিক চলে।
final latestAnnouncementProvider =
    FutureProvider.autoDispose<Announcement?>((ref) async {
  try {
    return await ref.watch(announcementRepositoryProvider).fetchLatest();
  } catch (_) {
    return null;
  }
});
