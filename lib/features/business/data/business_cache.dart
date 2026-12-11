import 'dart:convert';

import '../../../core/storage/local_cache.dart';
import '../domain/business.dart';

/// ব্যবসার তালিকা ও কোনটি বাছা আছে তা ফোনে রেখে দেয়, যাতে ইন্টারনেট ছাড়াও অ্যাপ খোলে।
class BusinessCache {
  static const _list = 'business';
  static const _selected = 'business_selected';

  static void saveAll(String userId, List<Business> list) {
    if (list.isEmpty) {
      LocalCache.delete(_list);
      return;
    }
    LocalCache.write(
      _list,
      jsonEncode({
        'uid': userId,
        'items': [
          for (final b in list)
            {
              'id': b.id,
              'owner_name': b.ownerName,
              'name': b.name,
              'address': b.address,
              'type': b.type.code,
            }
        ],
      }),
    );
  }

  static List<Business> loadAll(String userId) {
    final raw = LocalCache.read(_list);
    if (raw == null) return const [];
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['uid'] != userId) return const [];
      return [
        for (final i in (m['items'] as List).cast<Map<String, dynamic>>())
          Business(
            id: i['id'] as String,
            ownerName: i['owner_name'] as String,
            name: i['name'] as String,
            address: i['address'] as String?,
            type: BusinessType.fromCode(i['type'] as String),
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  static void saveSelected(String userId, String businessId) => LocalCache.write(
      _selected, jsonEncode({'uid': userId, 'id': businessId}));

  static String? loadSelected(String userId) {
    final raw = LocalCache.read(_selected);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return m['uid'] == userId ? m['id'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  static void clear() {
    LocalCache.delete(_list);
    LocalCache.delete(_selected);
  }
}
