import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/database_providers.dart';
import '../data/drift_notice_seen_store.dart';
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

/// নোটিফিকেশন পাতার জন্য; ত্রুটি হলে পাতা "লোড হয়নি" দেখায়।
final announcementsProvider =
    FutureProvider.autoDispose<List<Announcement>>((ref) =>
        ref.watch(announcementRepositoryProvider).fetchAll());

final noticeSeenStoreProvider = Provider<NoticeSeenStore>(
    (ref) => DriftNoticeSeenStore(ref.watch(databaseProvider)));

class NoticeSeenNotifier extends StateNotifier<DateTime?> {
  NoticeSeenNotifier(this._store) : super(null) {
    _store.load().then((v) {
      if (mounted && state == null) state = v;
    });
  }
  final NoticeSeenStore _store;

  Future<void> markSeen(DateTime at) async {
    state = at;
    await _store.save(at);
  }
}

final noticeSeenProvider =
    StateNotifierProvider<NoticeSeenNotifier, DateTime?>(
        (ref) => NoticeSeenNotifier(ref.watch(noticeSeenStoreProvider)));

/// না-পড়া নোটিশের সংখ্যা (অফলাইনে ০)।
final unreadNoticeCountProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(announcementsProvider).valueOrNull ?? const [];
  final seen = ref.watch(noticeSeenProvider);
  return list
      .where((a) =>
          a.createdAt != null && (seen == null || a.createdAt!.isAfter(seen)))
      .length;
});
