import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';

class DriftProductRepository implements ProductRepository {
  DriftProductRepository(
    this._db,
    this._businessId, {
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final String _businessId;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  Product _toDomain(ProductRow r, int stock) => Product(
        id: r.id,
        name: r.name,
        unit: ProductUnit.fromCode(r.unit),
        salePricePaisa: r.salePricePaisa,
        costPricePaisa: r.costPricePaisa,
        stockMilli: stock,
      );

  void _validate(String name, int salePricePaisa, int costPricePaisa) {
    if (name.trim().isEmpty) {
      throw const AppException('পণ্যের নাম লিখুন।');
    }
    if (salePricePaisa < 0 || costPricePaisa < 0) {
      throw const AppException('দাম ঋণাত্মক হতে পারে না।');
    }
  }

  @override
  Stream<List<Product>> watchAll() {
    final sum = _db.stockMovements.deltaMilli.sum();
    final query = _db.select(_db.products).join([
      leftOuterJoin(
        _db.stockMovements,
        _db.stockMovements.productId.equalsExp(_db.products.id),
      ),
    ])
      ..addColumns([sum])
      ..where(_db.products.businessId.equals(_businessId) &
          _db.products.archivedAt.isNull())
      ..groupBy([_db.products.id])
      ..orderBy([OrderingTerm.asc(_db.products.name)]);
    return query.watch().map(
          (rows) => [
            for (final r in rows)
              _toDomain(r.readTable(_db.products), r.read(sum) ?? 0),
          ],
        );
  }

  Future<int> _stockOf(String productId) async {
    final sum = _db.stockMovements.deltaMilli.sum();
    final q = _db.selectOnly(_db.stockMovements)
      ..addColumns([sum])
      ..where(_db.stockMovements.productId.equals(productId) &
          _db.stockMovements.businessId.equals(_businessId));
    final row = await q.getSingle();
    return row.read(sum) ?? 0;
  }

  Future<void> _insertMovement({
    required String productId,
    required StockMovementKind kind,
    required int deltaMilli,
    required String? reason,
    required DateTime at,
  }) {
    return _db.into(_db.stockMovements).insert(
          StockMovementsCompanion.insert(
            id: _uuid.v4(),
            businessId: _businessId,
            productId: productId,
            kind: kind.code,
            deltaMilli: deltaMilli,
            reason: Value(reason),
            createdAt: at,
          ),
        );
  }

  @override
  Future<Product> add({
    required String name,
    required ProductUnit unit,
    required int salePricePaisa,
    required int costPricePaisa,
    required int openingStockMilli,
  }) async {
    _validate(name, salePricePaisa, costPricePaisa);
    if (openingStockMilli < 0) {
      throw const AppException('শুরুর স্টক ঋণাত্মক হতে পারে না।');
    }
    final id = _uuid.v4();
    final at = _now();
    await _db.transaction(() async {
      await _db.into(_db.products).insert(
            ProductsCompanion.insert(
              id: id,
              businessId: _businessId,
              name: name.trim(),
              unit: unit.code,
              salePricePaisa: salePricePaisa,
              costPricePaisa: costPricePaisa,
              createdAt: at,
              updatedAt: at,
            ),
          );
      if (openingStockMilli > 0) {
        await _insertMovement(
          productId: id,
          kind: StockMovementKind.opening,
          deltaMilli: openingStockMilli,
          reason: null,
          at: at,
        );
      }
    });
    return Product(
      id: id,
      name: name.trim(),
      unit: unit,
      salePricePaisa: salePricePaisa,
      costPricePaisa: costPricePaisa,
      stockMilli: openingStockMilli,
    );
  }

  @override
  Future<void> update(
    String id, {
    required String name,
    required int salePricePaisa,
    required int costPricePaisa,
  }) async {
    _validate(name, salePricePaisa, costPricePaisa);
    final changed = await (_db.update(_db.products)
          ..where((t) => t.id.equals(id) & t.businessId.equals(_businessId)))
        .write(
      ProductsCompanion(
        name: Value(name.trim()),
        salePricePaisa: Value(salePricePaisa),
        costPricePaisa: Value(costPricePaisa),
        updatedAt: Value(_now()),
      ),
    );
    if (changed == 0) throw const AppException('পণ্যটি পাওয়া যায়নি।');
  }

  @override
  Future<void> adjustStock(
    String productId, {
    required int deltaMilli,
    required String reason,
  }) async {
    if (deltaMilli == 0) {
      throw const AppException('পরিমাণ শূন্য হতে পারে না।');
    }
    if (reason.trim().isEmpty) {
      throw const AppException('সমন্বয়ের কারণ বাছুন।');
    }
    await _db.transaction(() async {
      final exists = await (_db.select(_db.products)
            ..where((t) =>
                t.id.equals(productId) & t.businessId.equals(_businessId)))
          .getSingleOrNull();
      if (exists == null) throw const AppException('পণ্যটি পাওয়া যায়নি।');
      final current = await _stockOf(productId);
      if (current + deltaMilli < 0) {
        throw const AppException('স্টকের চেয়ে বেশি কমানো যাবে না।');
      }
      await _insertMovement(
        productId: productId,
        kind: StockMovementKind.adjustment,
        deltaMilli: deltaMilli,
        reason: reason.trim(),
        at: _now(),
      );
    });
  }

  @override
  Future<void> archive(String id) async {
    final at = _now();
    final changed = await (_db.update(_db.products)
          ..where((t) => t.id.equals(id) & t.businessId.equals(_businessId)))
        .write(ProductsCompanion(archivedAt: Value(at), updatedAt: Value(at)));
    if (changed == 0) throw const AppException('পণ্যটি পাওয়া যায়নি।');
  }

  @override
  Stream<List<StockMovement>> watchMovements(String productId) {
    final q = _db.select(_db.stockMovements)
      ..where((t) =>
          t.productId.equals(productId) & t.businessId.equals(_businessId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return q.watch().map(
          (rows) => [
            for (final r in rows)
              StockMovement(
                id: r.id,
                kind: StockMovementKind.fromCode(r.kind),
                deltaMilli: r.deltaMilli,
                reason: r.reason,
                createdAt: r.createdAt,
              ),
          ],
        );
  }
}
