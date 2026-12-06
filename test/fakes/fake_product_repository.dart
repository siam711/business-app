import 'dart:async';

import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:business_app/features/products/domain/product_repository.dart';

class _Rec {
  _Rec(this.id, this.name, this.unit, this.sale, this.cost);
  final String id;
  String name;
  final ProductUnit unit;
  int sale;
  int cost;
  bool archived = false;
  final moves = <StockMovement>[];
  int get stock => moves.fold(0, (a, m) => a + m.deltaMilli);
}

/// UI পরীক্ষার জন্য মেমরির নকল। আসল নিয়মের পরীক্ষা Drift রিপোজিটরিতে।
class FakeProductRepository implements ProductRepository {
  final _recs = <_Rec>[];
  final _tick = StreamController<void>.broadcast();
  var _n = 0;

  List<Product> _snapshot() => [
        for (final r in _recs.where((r) => !r.archived))
          Product(
            id: r.id,
            name: r.name,
            unit: r.unit,
            salePricePaisa: r.sale,
            costPricePaisa: r.cost,
            stockMilli: r.stock,
          ),
      ];

  int get productCount => _recs.length;

  @override
  Stream<List<Product>> watchAll() async* {
    yield _snapshot();
    await for (final _ in _tick.stream) {
      yield _snapshot();
    }
  }

  @override
  Future<Product> add({
    required String name,
    required ProductUnit unit,
    required int salePricePaisa,
    required int costPricePaisa,
    required int openingStockMilli,
  }) async {
    final r = _Rec('p${++_n}', name.trim(), unit, salePricePaisa, costPricePaisa);
    if (openingStockMilli > 0) {
      r.moves.add(StockMovement(
        id: 'm${++_n}',
        kind: StockMovementKind.opening,
        deltaMilli: openingStockMilli,
        createdAt: DateTime(2026, 12, 6),
      ));
    }
    _recs.add(r);
    _tick.add(null);
    return _snapshot().firstWhere((p) => p.id == r.id);
  }

  @override
  Future<void> update(String id,
      {required String name,
      required int salePricePaisa,
      required int costPricePaisa}) async {
    final r = _recs.firstWhere((r) => r.id == id);
    r
      ..name = name.trim()
      ..sale = salePricePaisa
      ..cost = costPricePaisa;
    _tick.add(null);
  }

  @override
  Future<void> adjustStock(String productId,
      {required int deltaMilli, required String reason}) async {
    final r = _recs.firstWhere((r) => r.id == productId);
    if (r.stock + deltaMilli < 0) {
      throw const AppException('স্টকের চেয়ে বেশি কমানো যাবে না।');
    }
    r.moves.insert(
      0,
      StockMovement(
        id: 'm${++_n}',
        kind: StockMovementKind.adjustment,
        deltaMilli: deltaMilli,
        reason: reason,
        createdAt: DateTime(2026, 12, 6, 11),
      ),
    );
    _tick.add(null);
  }

  @override
  Future<void> archive(String id) async {
    _recs.firstWhere((r) => r.id == id).archived = true;
    _tick.add(null);
  }

  @override
  Stream<List<StockMovement>> watchMovements(String productId) async* {
    List<StockMovement> now() =>
        List.of(_recs.firstWhere((r) => r.id == productId).moves);
    yield now();
    await for (final _ in _tick.stream) {
      yield now();
    }
  }
}
