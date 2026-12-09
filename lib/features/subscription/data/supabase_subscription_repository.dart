import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/subscription.dart';

class SupabaseSubscriptionRepository implements SubscriptionRepository {
  SupabaseSubscriptionRepository(this._c);
  final SupabaseClient _c;

  @override
  Future<SubscriptionStatus> status() async {
    final r = await _c.rpc('my_subscription') as Map<String, dynamic>;
    return SubscriptionStatus(
      expiresAt: r['expires_at'] == null
          ? null
          : DateTime.parse('${r['expires_at']}').toLocal(),
      active: r['active'] == true,
      enforced: r['enforced'] == true,
      bkashNumber: '${r['bkash_number'] ?? ''}',
      nagadNumber: '${r['nagad_number'] ?? ''}',
      note: '${r['note'] ?? ''}',
    );
  }

  @override
  Future<List<SubscriptionPlan>> plans() async {
    final rows = await _c
        .from('subscription_plans')
        .select('id,name,months,price_paisa')
        .order('sort_order')
        .order('months');
    return [
      for (final r in rows)
        SubscriptionPlan(
          id: r['id'] as String,
          name: r['name'] as String,
          months: r['months'] as int,
          pricePaisa: r['price_paisa'] as int,
        ),
    ];
  }

  @override
  Future<List<PaymentRequest>> myRequests() async {
    final rows = await _c
        .from('payment_requests')
        .select('id,plan_name,months,amount_paisa,method,trx_id,status,reject_reason,created_at')
        .order('created_at', ascending: false)
        .limit(20);
    return [
      for (final r in rows)
        PaymentRequest(
          id: r['id'] as String,
          planName: r['plan_name'] as String,
          months: r['months'] as int,
          amountPaisa: r['amount_paisa'] as int,
          method: PayMethod.values.firstWhere((m) => m.code == r['method']),
          trxId: r['trx_id'] as String,
          status: PaymentStatus.values.firstWhere((s) => s.name == r['status']),
          rejectReason: r['reject_reason'] as String?,
          createdAt: DateTime.parse('${r['created_at']}').toLocal(),
        ),
    ];
  }

  @override
  Future<void> submit({
    required String planId,
    required PayMethod method,
    required String senderNumber,
    required String trxId,
  }) =>
      _c.rpc('submit_payment_request', params: {
        'p_plan': planId,
        'p_method': method.code,
        'p_sender': senderNumber,
        'p_trx': trxId,
      });
}
