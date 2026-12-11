import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_support_repository.dart';
import '../domain/support_request.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
    (ref) => SupabaseSupportRepository(Supabase.instance.client));

final mySupportRequestsProvider =
    FutureProvider.autoDispose<List<SupportRequest>>(
        (ref) => ref.watch(supportRepositoryProvider).fetchMine());

final helplineNumberProvider = FutureProvider.autoDispose<String>(
    (ref) => ref.watch(supportRepositoryProvider).helplineNumber());
