import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/database_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../parties/data/drift_party_repository.dart';
import '../../parties/domain/party.dart';
import '../data/business_cache.dart';
import '../data/supabase_business_repository.dart';
import '../domain/business.dart';
import '../domain/business_repository.dart';

final businessRepositoryProvider = Provider<BusinessRepository>(
  (ref) => SupabaseBusinessRepository(Supabase.instance.client),
);

/// লগইন করা ব্যবহারকারীর সব ব্যবসা (পুরোনোটি আগে)। ইন্টারনেট না থাকলে ফোনে রাখা তালিকা।
final myBusinessesProvider = FutureProvider<List<Business>>((ref) async {
  final userId = ref.watch(currentUserIdProvider).valueOrNull;
  if (userId == null) return const [];
  try {
    // নেট ধীর হলে ৩ সেকেন্ড পর ফোনে রাখা তালিকায় চলে যায়, যাতে অ্যাপ ঝুলে না থাকে।
    final list = await ref
        .watch(businessRepositoryProvider)
        .fetchAll()
        .timeout(const Duration(seconds: 3));
    BusinessCache.saveAll(userId, list);
    return list;
  } catch (_) {
    final cached = BusinessCache.loadAll(userId);
    if (cached.isNotEmpty) return cached;
    rethrow;
  }
});

/// কোন ব্যবসাটি এখন খোলা; ফোনে মনে রাখা হয়।
final selectedBusinessIdProvider = StateProvider<String?>((ref) {
  final userId = ref.watch(currentUserIdProvider).valueOrNull;
  return userId == null ? null : BusinessCache.loadSelected(userId);
});

/// এখন খোলা ব্যবসা। বাছা ব্যবসা না পেলে প্রথম (প্রাইমারি) ব্যবসা।
final myBusinessProvider = FutureProvider<Business?>((ref) async {
  final list = await ref.watch(myBusinessesProvider.future);
  if (list.isEmpty) return null;
  final id = ref.watch(selectedBusinessIdProvider);
  return list.firstWhere((b) => b.id == id, orElse: () => list.first);
});

/// ব্যবসা বদলে নেয় ও মনে রাখে।
void selectBusiness(WidgetRef ref, String businessId) {
  final userId = ref.read(currentUserIdProvider).valueOrNull;
  if (userId != null) BusinessCache.saveSelected(userId, businessId);
  ref.read(selectedBusinessIdProvider.notifier).state = businessId;
}

class BusinessSummary {
  const BusinessSummary(
      {required this.customers, required this.suppliers, required this.dueToMePaisa});
  final int customers;
  final int suppliers;

  /// কাস্টমারদের কাছে মোট পাওনা (অগ্রিম বাদ)।
  final int dueToMePaisa;
}

/// তালিকায় প্রতিটি ব্যবসার নিচে দেখানো সারাংশ (ফোনের ডেটা থেকে)।
final businessSummaryProvider =
    FutureProvider.autoDispose.family<BusinessSummary, String>((ref, id) async {
  final repo = DriftPartyRepository(ref.watch(databaseProvider), id);
  final customers = await repo.watchAll(PartyKind.customer).first;
  final suppliers = await repo.watchAll(PartyKind.supplier).first;
  final due = customers.fold<int>(
      0, (a, p) => a + (p.balancePaisa > 0 ? p.balancePaisa : 0));
  return BusinessSummary(
      customers: customers.length, suppliers: suppliers.length, dueToMePaisa: due);
});
