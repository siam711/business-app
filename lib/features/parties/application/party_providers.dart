import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../business/application/business_providers.dart';
import '../data/drift_party_repository.dart';
import '../domain/party.dart';
import '../domain/party_repository.dart';

final partyRepositoryProvider = Provider<PartyRepository>((ref) {
  final business = ref.watch(myBusinessProvider).valueOrNull;
  if (business == null) throw StateError('ব্যবসা পাওয়া যায়নি');
  return DriftPartyRepository(ref.watch(databaseProvider), business.id);
});

final partiesProvider =
    StreamProvider.autoDispose.family<List<Party>, PartyKind>(
  (ref, kind) => ref.watch(partyRepositoryProvider).watchAll(kind),
);

final partyProvider = Provider.autoDispose.family<Party?, String>((ref, id) {
  for (final kind in PartyKind.values) {
    final hit = ref
        .watch(partiesProvider(kind))
        .valueOrNull
        ?.where((p) => p.id == id)
        .firstOrNull;
    if (hit != null) return hit;
  }
  return null;
});

final partyEntriesProvider =
    StreamProvider.autoDispose.family<List<PartyEntry>, String>(
  (ref, id) => ref.watch(partyRepositoryProvider).watchEntries(id),
);

/// মোট বাকি (শুধু ধনাত্মক হিসাবগুলোর যোগফল; অগ্রিম জমা বাদ)।
final totalOutstandingProvider =
    Provider.autoDispose.family<int?, PartyKind>((ref, kind) {
  final list = ref.watch(partiesProvider(kind)).valueOrNull;
  if (list == null) return null;
  return list.fold<int>(0, (a, p) => a + (p.balancePaisa > 0 ? p.balancePaisa : 0));
});
