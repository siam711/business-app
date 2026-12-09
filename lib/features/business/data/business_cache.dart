import 'dart:convert';

import '../../../core/storage/local_cache.dart';
import '../domain/business.dart';

/// ব্যবসার তথ্য ফোনে রেখে দেয়, যাতে ইন্টারনেট ছাড়াও অ্যাপ খোলে।
class BusinessCache {
  static const _name = 'business';

  static void save(String userId, Business b) {
    LocalCache.write(
      _name,
      jsonEncode({
        'uid': userId,
        'id': b.id,
        'owner_name': b.ownerName,
        'name': b.name,
        'address': b.address,
        'type': b.type.code,
      }),
    );
  }

  static Business? load(String userId) {
    final raw = LocalCache.read(_name);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['uid'] != userId) return null;
      return Business(
        id: m['id'] as String,
        ownerName: m['owner_name'] as String,
        name: m['name'] as String,
        address: m['address'] as String?,
        type: BusinessType.fromCode(m['type'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  static void clear() => LocalCache.delete(_name);
}
