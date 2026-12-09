import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/admin_subscription.dart';

class SupabaseAdminSubscriptionRepository implements AdminSubscriptionRepository {
  SupabaseAdminSubscriptionRepository(this._c);
  final SupabaseClient _c;

  @override
  Future<List<AdminPayment>> payments() async {
    final rows = await _c.rpc('admin_payment_requests', params: {'p_status': null}) as List;
    return [
      for (final r in rows)
        AdminPayment(
          id: r['id'] as String,
          fullName: r['full_name'] as String?,
          phone: r['phone'] as String?,
          email: r['email'] as String?,
          planName: r['plan_name'] as String,
          months: r['months'] as int,
          amountPaisa: r['amount_paisa'] as int,
          method: r['method'] as String,
          senderNumber: r['sender_number'] as String,
          trxId: r['trx_id'] as String,
          status: r['status'] as String,
          rejectReason: r['reject_reason'] as String?,
          createdAt: DateTime.parse('${r['created_at']}').toLocal(),
        ),
    ];
  }

  @override
  Future<void> decide(String id, {required bool approve, String? reason}) =>
      _c.rpc('admin_decide_payment',
          params: {'p_id': id, 'p_approve': approve, 'p_reason': reason});

  @override
  Future<List<AdminPlan>> plans() async {
    final rows = await _c.rpc('admin_plans') as List;
    return [
      for (final r in rows)
        AdminPlan(
          id: r['id'] as String,
          name: r['name'] as String,
          months: r['months'] as int,
          pricePaisa: r['price_paisa'] as int,
          active: r['active'] as bool,
          sortOrder: r['sort_order'] as int,
        ),
    ];
  }

  @override
  Future<void> savePlan({
    String? id,
    required String name,
    required int months,
    required int pricePaisa,
    required bool active,
    required int sortOrder,
  }) =>
      _c.rpc('admin_save_plan', params: {
        'p_id': id,
        'p_name': name,
        'p_months': months,
        'p_price': pricePaisa,
        'p_active': active,
        'p_sort': sortOrder,
      });

  @override
  Future<Map<String, String>> settings() async {
    final rows = await _c.rpc('admin_settings') as List;
    return {for (final r in rows) r['key'] as String: '${r['value']}'};
  }

  @override
  Future<void> setSetting(String key, String value) =>
      _c.rpc('admin_set_setting', params: {'p_key': key, 'p_value': value});

  @override
  Future<void> grant(String userId, int months) => _c
      .rpc('admin_grant_subscription', params: {'p_user': userId, 'p_months': months});
}
