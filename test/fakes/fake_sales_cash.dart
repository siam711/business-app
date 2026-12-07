import 'dart:async';

import 'package:business_app/features/cash/domain/cash_repository.dart';
import 'package:business_app/features/cash/domain/cash_txn.dart';
import 'package:business_app/features/purchases/domain/purchase.dart';
import 'package:business_app/features/purchases/domain/purchases_repository.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:business_app/features/sales/domain/sales_repository.dart';

class FakeCashRepository implements CashRepository {
  FakeCashRepository([this.balance = 0, this.todayExpenses = 0]);
  final int balance;
  final int todayExpenses;
  final deposits = <int>[];
  final expenses = <(int, ExpenseCategory)>[];

  @override
  Stream<int> watchBalance() => Stream.value(balance);

  @override
  Future<void> addDeposit({required int amountPaisa, String? note}) async =>
      deposits.add(amountPaisa);

  @override
  Future<void> addExpense({
    required int amountPaisa,
    required ExpenseCategory category,
    String? note,
  }) async =>
      expenses.add((amountPaisa, category));

  @override
  Future<void> reverse(String id, {required String reason}) async {}

  @override
  Stream<List<CashTxn>> watchTransactions() => Stream.value(const []);

  @override
  Stream<int> watchTodayExpenses() => Stream.value(todayExpenses);
}

/// UI পরীক্ষার নকল; আসল নিয়মের পরীক্ষা Drift রিপোজিটরিতে।
class FakeSalesRepository implements SalesRepository {
  FakeSalesRepository({this.today = SalesToday.zero});
  final SalesToday today;
  final sales = <Sale>[];
  final confirmed =
      <({String? partyId, List<SaleLineInput> lines, int paid})>[];
  final _tick = StreamController<void>.broadcast();

  @override
  Future<Sale> confirmSale({
    String? partyId,
    required List<SaleLineInput> lines,
    required int paidPaisa,
    String? note,
  }) async {
    confirmed.add((partyId: partyId, lines: lines, paid: paidPaisa));
    final total = lines.fold<int>(
        0, (a, l) => a + saleLineTotal(l.unitPricePaisa, l.qtyMilli));
    final s = Sale(
      id: 's${sales.length}',
      partyId: partyId,
      totalPaisa: total,
      paidPaisa: paidPaisa,
      status: SaleStatus.confirmed,
      createdAt: DateTime(2026, 12, 7, 10),
    );
    sales.insert(0, s);
    _tick.add(null);
    return s;
  }

  @override
  Future<void> cancelSale(String id, {required String reason}) async {}

  @override
  Stream<List<Sale>> watchRecent({int? limit}) async* {
    yield List.of(sales);
    await for (final _ in _tick.stream) {
      yield List.of(sales);
    }
  }

  @override
  Stream<Sale?> watchSale(String id) =>
      Stream.value(sales.where((s) => s.id == id).firstOrNull);

  @override
  Stream<SalesToday> watchToday() => Stream.value(today);
}

class FakePurchasesRepository implements PurchasesRepository {
  final purchases = <Purchase>[];
  final confirmed =
      <({String? partyId, List<PurchaseLineInput> lines, int paid})>[];
  final _tick = StreamController<void>.broadcast();

  @override
  Future<Purchase> confirmPurchase({
    String? partyId,
    required List<PurchaseLineInput> lines,
    required int paidPaisa,
    String? note,
  }) async {
    confirmed.add((partyId: partyId, lines: lines, paid: paidPaisa));
    final total = lines.fold<int>(
        0, (a, l) => a + saleLineTotal(l.unitCostPaisa, l.qtyMilli));
    final p = Purchase(
      id: 'p${purchases.length}',
      partyId: partyId,
      totalPaisa: total,
      paidPaisa: paidPaisa,
      status: PurchaseStatus.confirmed,
      createdAt: DateTime(2026, 12, 7, 11),
    );
    purchases.insert(0, p);
    _tick.add(null);
    return p;
  }

  @override
  Future<void> cancelPurchase(String id, {required String reason}) async {}

  @override
  Stream<List<Purchase>> watchRecent({int? limit}) async* {
    yield List.of(purchases);
    await for (final _ in _tick.stream) {
      yield List.of(purchases);
    }
  }

  @override
  Stream<Purchase?> watchPurchase(String id) =>
      Stream.value(purchases.where((p) => p.id == id).firstOrNull);
}
