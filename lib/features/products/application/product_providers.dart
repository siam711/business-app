import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_product_repository.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftProductRepository(ref.watch(databaseProvider), business.id);
});

final productsProvider = StreamProvider.autoDispose<List<Product>>(
  (ref) => ref.watch(productRepositoryProvider).watchAll(),
);

final productProvider = Provider.autoDispose.family<Product?, String>(
  (ref, id) => ref
      .watch(productsProvider)
      .valueOrNull
      ?.where((p) => p.id == id)
      .firstOrNull,
);

final stockMovementsProvider =
    StreamProvider.autoDispose.family<List<StockMovement>, String>(
  (ref, id) => ref.watch(productRepositoryProvider).watchMovements(id),
);
