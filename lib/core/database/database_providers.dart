import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/application/auth_providers.dart';
import 'app_database.dart';

/// প্রতি ব্যবহারকারীর আলাদা ফোন-ডেটাবেজ ফাইল। লগইন না থাকলে খোলা যায় না।
final databaseProvider = Provider<AppDatabase>((ref) {
  final userId = ref.watch(currentUserIdProvider).valueOrNull;
  if (userId == null) {
    throw StateError('লগইন ছাড়া ডেটাবেজ খোলা যায় না');
  }
  final db = AppDatabase.forUser(userId);
  ref.onDispose(db.close);
  return db;
});

final launchCountProvider = FutureProvider<int>(
  (ref) => ref.watch(databaseProvider).recordLaunch(),
);
