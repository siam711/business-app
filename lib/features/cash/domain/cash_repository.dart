import 'cash_txn.dart';

abstract interface class CashRepository {
  /// বর্তমান নগদ (পয়সায়)।
  Stream<int> watchBalance();

  /// মালিকের নগদ টাকা ব্যবসায় জমা।
  Future<void> addDeposit({required int amountPaisa, String? note});

  Future<void> addExpense({
    required int amountPaisa,
    required ExpenseCategory category,
    String? note,
  });

  /// জমা বা খরচ বাতিল: উল্টো লেনদেন যোগ হয়, পুরোনোটি থেকে যায়।
  Future<void> reverse(String id, {required String reason});

  Stream<List<CashTxn>> watchTransactions();

  /// আজকের খরচ (বাতিল বাদে)।
  Stream<int> watchTodayExpenses();
}
