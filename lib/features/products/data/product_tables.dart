import 'package:drift/drift.dart';

@DataClassName('ProductRow')
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get unit => text()();
  IntColumn get salePricePaisa =>
      integer().check(salePricePaisa.isBiggerOrEqualValue(0))();
  IntColumn get costPricePaisa =>
      integer().check(costPricePaisa.isBiggerOrEqualValue(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// শুধু যোগ হয়; কখনো বদলানো বা মোছা হয় না।
@DataClassName('StockMovementRow')
class StockMovements extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get kind => text()();
  IntColumn get deltaMilli => integer()();
  TextColumn get reason => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
