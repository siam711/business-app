import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_plan_repository.dart';
import '../domain/plan.dart';

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftPlanRepository(ref.watch(databaseProvider), business.id);
});

final planProvider = FutureProvider.autoDispose<Plan>(
    (ref) => ref.watch(planRepositoryProvider).load());
