import 'dart:async';

import 'package:business_app/features/cash/domain/cash_repository.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:business_app/features/sales/domain/sales_repository.dart';

class FakeCashRepository implements CashRepository {
  FakeCashRepository([this.balance = 0]);
  final int balance;
  @override
  Stream<int> watchBalance() => Stream.value(balance);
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
