import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/features/parties/data/drift_party_repository.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/products/data/drift_product_repository.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('সংস্করণ ১ থেকে ৪: পুরোনো তথ্য থাকে, নতুন টেবিল চালু হয়', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      raw.execute(
          'CREATE TABLE app_meta (key TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY (key))');
      raw.execute("INSERT INTO app_meta VALUES ('launch_count', '5')");
      raw.execute('PRAGMA user_version = 1');
    }));
    addTearDown(db.close);

    expect(await db.recordLaunch(), 6); // পুরোনো ৫ হারায়নি

    final repo = DriftProductRepository(db, 'b1');
    await repo.add(
      name: 'চাল',
      unit: ProductUnit.kg,
      salePricePaisa: 7000,
      costPricePaisa: 6000,
      openingStockMilli: 2000,
    );
    expect((await repo.watchAll().first).single.stockMilli, 2000);

    // সংস্করণ ৩-৪-এর নতুন টেবিলও চালু
    final parties = DriftPartyRepository(db, 'b1');
    await parties.add(
        kind: PartyKind.customer, name: 'রহিম', openingBalancePaisa: 100);
    expect((await parties.watchAll(PartyKind.customer).first).single.balancePaisa,
        100);
  });
}
