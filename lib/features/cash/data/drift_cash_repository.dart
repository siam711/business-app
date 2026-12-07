import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/cash_repository.dart';
import '../domain/cash_txn.dart';
import 'cash_tables.dart';

class DriftCashRepository implements CashRepository {
  DriftCashRepository(this._db, this._businessId, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final String _businessId;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Stream<int> watchBalance() {
    final sum = _db.cashEntries.deltaPaisa.sum();
    final q = _db.selectOnly(_db.cashEntries)
      ..addColumns([sum])
      ..where(_db.cashEntries.businessId.equals(_businessId));
    return q.watchSingle().map((r) => r.read(sum) ?? 0);
  }

  String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<void> _insert(String kind, int delta,
          {String? refId, String? category, String? note}) =>
      _db.into(_db.cashEntries).insert(CashEntriesCompanion.insert(
            id: _uuid.v4(),
            businessId: _businessId,
            kind: kind,
            deltaPaisa: delta,
            refId: Value(refId),
            category: Value(category),
            note: Value(_clean(note)),
            createdAt: _now(),
          ));

  @override
  Future<void> addDeposit({required int amountPaisa, String? note}) async {
    if (amountPaisa <= 0) {
      throw const AppException('টাকার অঙ্ক শূন্যের বেশি হতে হবে।');
    }
    await _insert(CashKinds.deposit, amountPaisa, note: note);
  }

  @override
  Future<void> addExpense({
    required int amountPaisa,
    required ExpenseCategory category,
    String? note,
  }) async {
    if (amountPaisa <= 0) {
      throw const AppException('টাকার অঙ্ক শূন্যের বেশি হতে হবে।');
    }
    await _insert(CashKinds.expense, -amountPaisa,
        category: category.code, note: note);
  }

  @override
  Future<void> reverse(String id, {required String reason}) async {
    if (reason.trim().isEmpty) {
      throw const AppException('বাতিলের কারণ লিখুন।');
    }
    await _db.transaction(() async {
      final row = await (_db.select(_db.cashEntries)
            ..where((t) =>
                t.id.equals(id) &
                t.businessId.equals(_businessId) &
                t.kind.isIn([CashKinds.deposit, CashKinds.expense])))
          .getSingleOrNull();
      if (row == null) throw const AppException('লেনদেনটি পাওয়া যায়নি।');
      final done = await (_db.select(_db.cashEntries)
            ..where((t) =>
                t.refId.equals(id) & t.kind.equals(CashKinds.reversal)))
          .getSingleOrNull();
      if (done != null) throw const AppException('এটি আগেই বাতিল হয়েছে।');
      await _insert(CashKinds.reversal, -row.deltaPaisa,
          refId: id, note: reason);
    });
  }

  Selectable<CashEntryRow> _relevant() => _db.select(_db.cashEntries)
    ..where((t) =>
        t.businessId.equals(_businessId) &
        t.kind.isIn([CashKinds.deposit, CashKinds.expense, CashKinds.reversal]))
    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

  @override
  Stream<List<CashTxn>> watchTransactions() => _relevant().watch().map((rows) {
        final reversed = {
          for (final r in rows)
            if (r.kind == CashKinds.reversal) r.refId
        };
        return [
          for (final r in rows)
            if (r.kind != CashKinds.reversal)
              CashTxn(
                id: r.id,
                kind: r.kind == CashKinds.deposit
                    ? CashTxnKind.deposit
                    : CashTxnKind.expense,
                amountPaisa: r.deltaPaisa.abs(),
                category: ExpenseCategory.fromCode(r.category),
                note: r.note,
                createdAt: r.createdAt,
                reversed: reversed.contains(r.id),
              ),
        ];
      });

  @override
  Stream<int> watchTodayExpenses() {
    final n = _now();
    final start = DateTime(n.year, n.month, n.day);
    return _relevant().watch().map((rows) {
      final reversed = {
        for (final r in rows)
          if (r.kind == CashKinds.reversal) r.refId
      };
      var sum = 0;
      for (final r in rows) {
        if (r.kind == CashKinds.expense &&
            !reversed.contains(r.id) &&
            !r.createdAt.isBefore(start)) {
          sum += -r.deltaPaisa;
        }
      }
      return sum;
    });
  }
}
