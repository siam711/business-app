import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_sales_repository.dart';
import '../domain/sale.dart';
import '../domain/sales_repository.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftSalesRepository(ref.watch(databaseProvider), business.id);
});

/// limit null = সব।
final recentSalesProvider =
    StreamProvider.autoDispose.family<List<Sale>, int?>(
  (ref, limit) => ref.watch(salesRepositoryProvider).watchRecent(limit: limit),
);

final saleProvider = StreamProvider.autoDispose.family<Sale?, String>(
  (ref, id) => ref.watch(salesRepositoryProvider).watchSale(id),
);

final salesTodayProvider = StreamProvider.autoDispose<SalesToday>(
  (ref) => ref.watch(salesRepositoryProvider).watchToday(),
);
