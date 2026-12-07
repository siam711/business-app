import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_purchases_repository.dart';
import '../domain/purchase.dart';
import '../domain/purchases_repository.dart';

final purchasesRepositoryProvider = Provider<PurchasesRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftPurchasesRepository(ref.watch(databaseProvider), business.id);
});

final recentPurchasesProvider =
    StreamProvider.autoDispose.family<List<Purchase>, int?>(
  (ref, limit) =>
      ref.watch(purchasesRepositoryProvider).watchRecent(limit: limit),
);

final purchaseProvider = StreamProvider.autoDispose.family<Purchase?, String>(
  (ref, id) => ref.watch(purchasesRepositoryProvider).watchPurchase(id),
);
