import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_cache.dart';

/// দোকানের প্রোফাইল ছবির পথ (প্রতি ব্যবসায় আলাদা, শুধু এই ফোনে থাকে)।
final shopPhotoProvider = StateProvider.family<String?, String>(
    (ref, businessId) => LocalCache.read('shopphoto_$businessId'));

void saveShopPhoto(WidgetRef ref, String businessId, String? path) {
  if (path == null) {
    LocalCache.delete('shopphoto_$businessId');
  } else {
    LocalCache.write('shopphoto_$businessId', path);
  }
  ref.read(shopPhotoProvider(businessId).notifier).state = path;
}
