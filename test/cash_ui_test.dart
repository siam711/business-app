import 'package:business_app/features/cash/application/cash_providers.dart';
import 'package:business_app/features/cash/domain/cash_txn.dart';
import 'package:business_app/features/cash/presentation/cash_txn_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_sales_cash.dart';

Future<void> _open(WidgetTester t, FakeCashRepository repo, CashTxnKind k) async {
  await t.pumpWidget(ProviderScope(
    overrides: [cashRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(home: CashTxnFormScreen(kind: k)),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('টাকা জমা: অঙ্ক ছাড়া বন্ধ, নিশ্চিত করলে তবেই সংরক্ষণ', (t) async {
    final repo = FakeCashRepository();
    await _open(t, repo, CashTxnKind.deposit);
    FilledButton save() => t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
    expect(save().onPressed, isNull);
    await t.enterText(find.byType(TextField).first, '৫০০');
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
    await t.pumpAndSettle();
    expect(repo.deposits, isEmpty);
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('সংরক্ষণ করুন')));
    await t.pumpAndSettle();
    expect(repo.deposits, [50000]);
  });

  testWidgets('খরচ: খাত বেছে সংরক্ষণ', (t) async {
    final repo = FakeCashRepository();
    await _open(t, repo, CashTxnKind.expense);
    await t.enterText(find.byType(TextField).first, '১০০');
    await t.tap(find.text('দোকান ভাড়া'));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'সংরক্ষণ করুন'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('সংরক্ষণ করুন')));
    await t.pumpAndSettle();
    expect(repo.expenses.single, (10000, ExpenseCategory.rent));
  });
}
