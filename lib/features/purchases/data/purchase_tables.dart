import 'package:drift/drift.dart';

import '../../parties/data/party_tables.dart';
import '../../products/data/product_tables.dart';

@DataClassName('PurchaseRow')
class Purchases extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get partyId => text().nullable().references(Parties, #id)();
  IntColumn get totalPaisa => integer()();
  IntColumn get paidPaisa => integer()();
  TextColumn get status => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  TextColumn get cancelReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PurchaseItemRow')
class PurchaseItems extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get purchaseId => text().references(Purchases, #id)();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get productName => text()();
  IntColumn get qtyMilli => integer()();
  IntColumn get unitCostPaisa => integer()();
  IntColumn get linePaisa => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
