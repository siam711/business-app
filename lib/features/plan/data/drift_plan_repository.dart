import '../../../core/database/app_database.dart';
import '../domain/plan.dart';

class DriftPlanRepository implements PlanRepository {
  DriftPlanRepository(this._db, this._businessId);
  final AppDatabase _db;
  final String _businessId;

  String get _sales => 'plan_${_businessId}_sales';
  String get _profit => 'plan_${_businessId}_profit';

  Future<int?> _get(String k) async {
    final v = await _db.getMeta(k);
    final n = int.tryParse(v ?? '');
    return (n == null || n <= 0) ? null : n;
  }

  @override
  Future<Plan> load() async =>
      Plan(salesTargetPaisa: await _get(_sales), profitTargetPaisa: await _get(_profit));

  @override
  Future<void> save(Plan plan) async {
    await _db.setMeta(_sales, '${plan.salesTargetPaisa ?? 0}');
    await _db.setMeta(_profit, '${plan.profitTargetPaisa ?? 0}');
  }
}
