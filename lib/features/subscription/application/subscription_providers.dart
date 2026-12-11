import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_subscription_repository.dart';
import '../domain/subscription.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
    (ref) => SupabaseSubscriptionRepository(Supabase.instance.client));

final subscriptionStatusProvider = FutureProvider.autoDispose<SubscriptionStatus>(
    (ref) => ref.watch(subscriptionRepositoryProvider).status());
final subscriptionPlansProvider =
    FutureProvider.autoDispose<List<SubscriptionPlan>>(
        (ref) => ref.watch(subscriptionRepositoryProvider).plans());
final myPaymentRequestsProvider =
    FutureProvider.autoDispose<List<PaymentRequest>>(
        (ref) => ref.watch(subscriptionRepositoryProvider).myRequests());

/// পেমেন্ট যাচাইয়ের অপেক্ষার পপআপ কত সময় পরপর অবস্থা দেখবে (টেস্টে ছোট করা হয়)।
final paymentPollIntervalProvider =
    Provider<Duration>((ref) => const Duration(seconds: 8));
