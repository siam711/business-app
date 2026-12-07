import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_cash_repository.dart';
import '../domain/cash_repository.dart';

final cashRepositoryProvider = Provider<CashRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftCashRepository(ref.watch(databaseProvider), business.id);
});

final cashBalanceProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(cashRepositoryProvider).watchBalance(),
);
