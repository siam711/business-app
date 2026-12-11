import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/cash/data/cash_tables.dart';
import '../../features/parties/data/party_tables.dart';
import '../../features/purchases/data/purchase_tables.dart';
import '../../features/sales/data/sale_tables.dart';
import '../../features/products/data/product_tables.dart';

part 'app_database.g.dart';

class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [AppMeta, Products, StockMovements, Parties, PartyEntries, CashEntries, Sales, SaleItems, Purchases, PurchaseItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'business_app'));

  AppDatabase.forUser(String userId)
      : super(driftDatabase(name: 'business_$userId'));

  /// টেবিল বদলালে সংখ্যা বাড়াতে হবে এবং onUpgrade-এ ধাপ যোগ করতে হবে।
  @override
  int get schemaVersion => 7;

  /// পুরোনো তথ্য না ছুঁয়ে শুধু নতুন টেবিল যোগ হয়।
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(products);
            await m.createTable(stockMovements);
          }
          if (from < 3) {
            await m.createTable(parties);
            await m.createTable(partyEntries);
          }
          if (from < 4) {
            await m.createTable(cashEntries);
            await m.createTable(sales);
            await m.createTable(saleItems);
          }
          // ৪ থেকে আসলে নগদ টেবিলে নতুন ঘর; ৪-এর আগে থেকে এলে টেবিল নতুন করেই তৈরি হয়েছে
          if (from == 4) {
            await m.addColumn(cashEntries, cashEntries.category);
            await m.addColumn(cashEntries, cashEntries.note);
          }
          if (from < 5) {
            await m.createTable(purchases);
            await m.createTable(purchaseItems);
          }
          // ৩-৬ থেকে আসলে কাস্টমারের প্রোফাইল ছবির নতুন ঘর (৩-এর আগে থেকে এলে টেবিল নতুন করেই হয়েছে)
          if (from >= 3 && from < 7) {
            await m.addColumn(parties, parties.photoPath);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<String?> getMeta(String key) async =>
      (await (select(appMeta)..where((t) => t.key.equals(key)))
              .getSingleOrNull())
          ?.value;

  Future<void> setMeta(String key, String value) => into(appMeta)
      .insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: value));

  /// অ্যাপ কতবার খোলা হয়েছে তা এক বাড়িয়ে ফেরত দেয়।
  Future<int> recordLaunch() => transaction(() async {
        final row = await (select(appMeta)
              ..where((t) => t.key.equals('launch_count')))
            .getSingleOrNull();
        final next = (int.tryParse(row?.value ?? '') ?? 0) + 1;
        await into(appMeta).insertOnConflictUpdate(
          AppMetaCompanion.insert(key: 'launch_count', value: '$next'),
        );
        return next;
      });
}
