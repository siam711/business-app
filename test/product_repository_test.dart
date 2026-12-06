import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/products/data/drift_product_repository.dart';
import 'package:business_app/features/products/domain/product.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftProductRepository repo;
  var clock = DateTime(2026, 12, 6, 10);

  DateTime tick() => clock = clock.add(const Duration(minutes: 1));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftProductRepository(db, 'b1', now: tick);
  });
  tearDown(() => db.close());

  Future<Product> addRice({int opening = 10000}) => repo.add(
        name: 'চাল',
        unit: ProductUnit.kg,
        salePricePaisa: 7000,
        costPricePaisa: 6000,
        openingStockMilli: opening,
      );

  test('পণ্য যোগ: শুরুর স্টক লেনদেন হিসেবে জমা', () async {
    final p = await addRice();
    final list = await repo.watchAll().first;
    expect(list.single.name, 'চাল');
    expect(list.single.stockMilli, 10000);
    final moves = await repo.watchMovements(p.id).first;
    expect(moves.single.kind, StockMovementKind.opening);
    expect(moves.single.deltaMilli, 10000);
  });

  test('শুরুর স্টক না দিলে স্টক শূন্য, লেনদেন নেই', () async {
    final p = await addRice(opening: 0);
    expect((await repo.watchAll().first).single.stockMilli, 0);
    expect(await repo.watchMovements(p.id).first, isEmpty);
  });

  test('স্টক সমন্বয়: বাড়া-কমা সব জমা থাকে', () async {
    final p = await addRice();
    await repo.adjustStock(p.id, deltaMilli: 5000, reason: 'গণনায় পার্থক্য');
    await repo.adjustStock(p.id, deltaMilli: -3000, reason: 'নষ্ট বা ক্ষতি');
    expect((await repo.watchAll().first).single.stockMilli, 12000);
    final moves = await repo.watchMovements(p.id).first;
    expect(moves.length, 3);
    expect(moves.first.reason, 'নষ্ট বা ক্ষতি'); // নতুনটি আগে
  });

  test('স্টকের চেয়ে বেশি কমানো যায় না, কিছু বদলায় না', () async {
    final p = await addRice();
    await expectLater(
      repo.adjustStock(p.id, deltaMilli: -10001, reason: 'ভুল সংশোধন'),
      throwsA(isA<AppException>()),
    );
    expect((await repo.watchAll().first).single.stockMilli, 10000);
    expect((await repo.watchMovements(p.id).first).length, 1);
  });

  test('কারণ ছাড়া বা শূন্য পরিমাণ নয়', () async {
    final p = await addRice();
    await expectLater(repo.adjustStock(p.id, deltaMilli: 1000, reason: ' '),
        throwsA(isA<AppException>()));
    await expectLater(repo.adjustStock(p.id, deltaMilli: 0, reason: 'অন্যান্য'),
        throwsA(isA<AppException>()));
  });

  test('তালিকা থেকে সরালে হিসাব থেকে যায়', () async {
    final p = await addRice();
    await repo.archive(p.id);
    expect(await repo.watchAll().first, isEmpty);
    expect((await repo.watchMovements(p.id).first).length, 1);
  });

  test('নাম ও দাম বদলায়, স্টক বদলায় না', () async {
    final p = await addRice();
    await repo.update(p.id,
        name: 'মিনিকেট চাল', salePricePaisa: 7500, costPricePaisa: 6200);
    final got = (await repo.watchAll().first).single;
    expect(got.name, 'মিনিকেট চাল');
    expect(got.salePricePaisa, 7500);
    expect(got.stockMilli, 10000);
  });

  test('ভুল তথ্য নেওয়া হয় না', () async {
    await expectLater(
      repo.add(
          name: '  ',
          unit: ProductUnit.piece,
          salePricePaisa: 1,
          costPricePaisa: 1,
          openingStockMilli: 0),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      repo.add(
          name: 'x',
          unit: ProductUnit.piece,
          salePricePaisa: -1,
          costPricePaisa: 1,
          openingStockMilli: 0),
      throwsA(isA<AppException>()),
    );
    expect(await repo.watchAll().first, isEmpty);
  });

  test('এক ব্যবসা অন্যের পণ্য দেখে বা বদলায় না', () async {
    final p = await addRice();
    final other = DriftProductRepository(db, 'b2', now: tick);
    expect(await other.watchAll().first, isEmpty);
    await expectLater(
        other.adjustStock(p.id, deltaMilli: 1000, reason: 'অন্যান্য'),
        throwsA(isA<AppException>()));
    await expectLater(
        other.update(p.id, name: 'হ্যাক', salePricePaisa: 1, costPricePaisa: 1),
        throwsA(isA<AppException>()));
    await expectLater(other.archive(p.id), throwsA(isA<AppException>()));
    expect(await other.watchMovements(p.id).first, isEmpty);
    expect((await repo.watchAll().first).single.name, 'চাল');
  });
}
