abstract interface class CashRepository {
  /// বর্তমান নগদ (পয়সায়)।
  Stream<int> watchBalance();
}
