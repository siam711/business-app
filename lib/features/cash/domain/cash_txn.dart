enum CashTxnKind {
  deposit('deposit', 'টাকা জমা'),
  expense('expense', 'খরচ');

  const CashTxnKind(this.code, this.label);
  final String code;
  final String label;
}

enum ExpenseCategory {
  rent('rent', 'দোকান ভাড়া'),
  salary('salary', 'বেতন'),
  utility('utility', 'বিদ্যুৎ ও অন্যান্য বিল'),
  transport('transport', 'পরিবহন'),
  food('food', 'খাবার ও নাস্তা'),
  repair('repair', 'মেরামত'),
  other('other', 'অন্যান্য');

  const ExpenseCategory(this.code, this.label);
  final String code;
  final String label;

  static ExpenseCategory? fromCode(String? c) {
    for (final e in ExpenseCategory.values) {
      if (e.code == c) return e;
    }
    return null;
  }
}

class CashTxn {
  const CashTxn({
    required this.id,
    required this.kind,
    required this.amountPaisa,
    this.category,
    this.note,
    required this.createdAt,
    this.reversed = false,
  });
  final String id;
  final CashTxnKind kind;

  /// সবসময় ধনাত্মক; দিক বোঝায় kind।
  final int amountPaisa;
  final ExpenseCategory? category;
  final String? note;
  final DateTime createdAt;
  final bool reversed;
}
