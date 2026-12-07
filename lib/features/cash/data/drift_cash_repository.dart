import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/cash_repository.dart';

class DriftCashRepository implements CashRepository {
  DriftCashRepository(this._db, this._businessId);
  final AppDatabase _db;
  final String _businessId;

  @override
  Stream<int> watchBalance() {
    final sum = _db.cashEntries.deltaPaisa.sum();
    final q = _db.selectOnly(_db.cashEntries)
      ..addColumns([sum])
      ..where(_db.cashEntries.businessId.equals(_businessId));
    return q.watchSingle().map((r) => r.read(sum) ?? 0);
  }
}
