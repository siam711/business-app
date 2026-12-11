import 'package:business_app/features/announcements/domain/announcement.dart';
import 'package:business_app/features/support/domain/support_request.dart';

class FakeNoticeSeenStore implements NoticeSeenStore {
  DateTime? saved;
  @override
  Future<DateTime?> load() async => saved;
  @override
  Future<void> save(DateTime at) async => saved = at;
}

class FakeAnnouncementRepository implements AnnouncementRepository {
  FakeAnnouncementRepository(this.items);
  final List<Announcement> items;
  @override
  Future<Announcement?> fetchLatest() async => items.isEmpty ? null : items.first;
  @override
  Future<List<Announcement>> fetchAll() async => items;
}

class FakeSupportRepository implements SupportRepository {
  final sent = <String>[];
  bool fail = false;
  String phone = '';
  @override
  Future<void> send(String message) async {
    if (fail) throw Exception('offline');
    sent.add(message);
  }

  @override
  Future<String> helplineNumber() async => phone;

  @override
  Future<List<SupportRequest>> fetchMine() async => [
        for (var i = 0; i < sent.length; i++)
          SupportRequest(
              id: '$i',
              message: sent[i],
              createdAt: DateTime(2026, 12, 7),
              reply: i == 0 ? 'ধন্যবাদ, দেখছি' : null),
      ];
}
