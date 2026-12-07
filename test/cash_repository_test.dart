import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/cash/data/drift_cash_repository.dart';
import 'package:business_app/features/cash/domain/cash_txn.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftCashRepository cash;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    cash = DriftCashRepository(db, 'b1');
  });
  tearDown(() => db.close());

  test('জমা নগদ বাড়ায়, খরচ কমায়', () async {
    await cash.addDeposit(amountPaisa: 100000, note: 'মালিকের টাকা');
    await cash.addExpense(
        amountPaisa: 30000, category: ExpenseCategory.rent, note: 'ভাড়া');
    expect(await cash.watchBalance().first, 70000);
    final t = await cash.watchTransactions().first;
    expect(t.length, 2);
    expect(t.firstWhere((x) => x.kind == CashTxnKind.expense).category,
        ExpenseCategory.rent);
  });

  test('শূন্য বা ঋণাত্মক অঙ্ক নেওয়া হয় না', () async {
    await expectLater(cash.addDeposit(amountPaisa: 0),
        throwsA(isA<AppException>()));
    await expectLater(
        cash.addExpense(amountPaisa: -5, category: ExpenseCategory.other),
        throwsA(isA<AppException>()));
    expect(await cash.watchBalance().first, 0);
  });

  test('আজকের খরচ গোনা হয়; বাতিল করলে বাদ যায়, নগদ ফেরে', () async {
    await cash.addDeposit(amountPaisa: 50000);
    await cash.addExpense(amountPaisa: 10000, category: ExpenseCategory.food);
    await cash.addExpense(amountPaisa: 5000, category: ExpenseCategory.other);
    expect(await cash.watchTodayExpenses().first, 15000);
    final food = (await cash.watchTransactions().first)
        .firstWhere((t) => t.category == ExpenseCategory.food);
    await expectLater(
        cash.reverse(food.id, reason: ' '), throwsA(isA<AppException>()));
    await cash.reverse(food.id, reason: 'ভুল এন্ট্রি');
    expect(await cash.watchTodayExpenses().first, 5000);
    expect(await cash.watchBalance().first, 45000);
    final after = await cash.watchTransactions().first;
    expect(after.length, 3); // ইতিহাস থাকে
    expect(after.firstWhere((t) => t.id == food.id).reversed, isTrue);
    await expectLater(cash.reverse(food.id, reason: 'আবার'),
        throwsA(isA<AppException>()));
  });

  test('গতকালের খরচ আজকে গোনা হয় না', () async {
    final yesterday = DriftCashRepository(db, 'b1',
        now: () => DateTime.now().subtract(const Duration(days: 1)));
    await yesterday.addExpense(
        amountPaisa: 9000, category: ExpenseCategory.rent);
    expect(await cash.watchTodayExpenses().first, 0);
    expect(await cash.watchBalance().first, -9000);
  });

  test('অন্য ব্যবসার নগদ আলাদা', () async {
    await cash.addDeposit(amountPaisa: 1000);
    final other = DriftCashRepository(db, 'b2');
    expect(await other.watchBalance().first, 0);
    expect(await other.watchTransactions().first, isEmpty);
  });
}
