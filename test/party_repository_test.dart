import 'package:business_app/core/database/app_database.dart';
import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/parties/data/drift_party_repository.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftPartyRepository repo;
  var clock = DateTime(2026, 12, 7, 10);
  DateTime tick() => clock = clock.add(const Duration(minutes: 1));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftPartyRepository(db, 'b1', now: tick);
  });
  tearDown(() => db.close());

  Future<Party> rahim({int opening = 50000}) => repo.add(
        kind: PartyKind.customer,
        name: 'রহিম',
        phone: '01712345678',
        openingBalancePaisa: opening,
      );

  test('যোগ: শুরুর বাকি লেনদেন হিসেবে জমা, বাকি ঠিক', () async {
    final p = await rahim();
    final list = await repo.watchAll(PartyKind.customer).first;
    expect(list.single.name, 'রহিম');
    expect(list.single.balancePaisa, 50000);
    final e = await repo.watchEntries(p.id).first;
    expect(e.single.kind, PartyEntryKind.opening);
  });

  test('কাস্টমার ও সাপ্লায়ার আলাদা তালিকা', () async {
    await rahim();
    await repo.add(
        kind: PartyKind.supplier, name: 'করিম ট্রেডার্স', openingBalancePaisa: 0);
    expect((await repo.watchAll(PartyKind.customer).first).length, 1);
    final s = await repo.watchAll(PartyKind.supplier).first;
    expect(s.single.name, 'করিম ট্রেডার্স');
  });

  test('অন্য ব্যবসার তথ্য দেখা যায় না', () async {
    await rahim();
    final other = DriftPartyRepository(db, 'b2');
    expect(await other.watchAll(PartyKind.customer).first, isEmpty);
  });

  test('টাকা পেলে বাকি কমে; বেশি লেখা যায় না', () async {
    final p = await rahim();
    await repo.recordPayment(p.id, amountPaisa: 20000, note: 'নগদ');
    expect((await repo.watchAll(PartyKind.customer).first).single.balancePaisa,
        30000);
    await expectLater(repo.recordPayment(p.id, amountPaisa: 30001),
        throwsA(isA<AppException>()));
    await expectLater(repo.recordPayment(p.id, amountPaisa: 0),
        throwsA(isA<AppException>()));
    expect((await repo.watchAll(PartyKind.customer).first).single.balancePaisa,
        30000);
  });

  test('সমন্বয়: কারণ লাগে, বাকি ঋণাত্মক হয় না, ইতিহাস থাকে', () async {
    final p = await rahim();
    await expectLater(repo.adjust(p.id, deltaPaisa: 100, reason: ' '),
        throwsA(isA<AppException>()));
    await expectLater(repo.adjust(p.id, deltaPaisa: -50001, reason: 'ভুল'),
        throwsA(isA<AppException>()));
    await repo.adjust(p.id, deltaPaisa: -1000, reason: 'ভুল হিসাব');
    final e = await repo.watchEntries(p.id).first;
    expect(e.length, 2); // পুরোনোটি মোছা হয়নি
    expect(e.first.kind, PartyEntryKind.adjustment);
    expect((await repo.watchAll(PartyKind.customer).first).single.balancePaisa,
        49000);
  });

  test('বাকি থাকলে সরানো যায় না; শূন্য হলে সরে যায়, ইতিহাস থাকে', () async {
    final p = await rahim();
    await expectLater(repo.archive(p.id), throwsA(isA<AppException>()));
    await repo.recordPayment(p.id, amountPaisa: 50000);
    await repo.archive(p.id);
    expect(await repo.watchAll(PartyKind.customer).first, isEmpty);
    expect((await repo.watchEntries(p.id).first).length, 2);
  });

  test('নাম ফাঁকা হলে যোগ হয় না; নাম-ফোন বদল', () async {
    await expectLater(
        repo.add(kind: PartyKind.customer, name: ' ', openingBalancePaisa: 0),
        throwsA(isA<AppException>()));
    final p = await rahim();
    await repo.update(p.id, name: 'আব্দুর রহিম', phone: '', address: 'ঢাকা');
    final got = (await repo.watchAll(PartyKind.customer).first).single;
    expect(got.name, 'আব্দুর রহিম');
    expect(got.phone, isNull);
    expect(got.address, 'ঢাকা');
  });

  test('বাকি যোগ: বাকি বাড়ে, নগদে হাত পড়ে না, ছবির পথ থাকে', () async {
    final p = await rahim(opening: 0);
    await repo.recordCredit(p.id,
        amountPaisa: 30000, note: 'চাল', photoPath: '/data/x.jpg');
    final list = await repo.watchAll(PartyKind.customer).first;
    expect(list.single.balancePaisa, 30000);
    final e = (await repo.watchEntries(p.id).first).single;
    expect(e.kind, PartyEntryKind.credit);
    expect(e.deltaPaisa, 30000);
    expect(e.note, 'চাল');
    expect(e.photoPath, '/data/x.jpg');
    expect((await db.select(db.cashEntries).get()), isEmpty);
  });

  test('বাকি যোগ: শূন্য বা ভবিষ্যতের তারিখ চলবে না', () async {
    final p = await rahim(opening: 0);
    await expectLater(
        repo.recordCredit(p.id, amountPaisa: 0), throwsA(isA<AppException>()));
    await expectLater(
        repo.recordCredit(p.id,
            amountPaisa: 100, at: DateTime(2026, 12, 20)),
        throwsA(isA<AppException>()));
    await expectLater(
        repo.recordPayment(p.id, amountPaisa: 100, at: DateTime(2026, 12, 20)),
        throwsA(isA<AppException>()));
    expect((await repo.watchEntries(p.id).first), isEmpty);
  });

  test('পুরোনো তারিখ: ইতিহাসে সঠিক ক্রমে, জমার নগদও সেই দিনে', () async {
    final p = await rahim(opening: 50000);
    await repo.recordPayment(p.id,
        amountPaisa: 10000, at: DateTime(2026, 12, 3));
    await repo.recordCredit(p.id, amountPaisa: 5000); // আজ
    final e = await repo.watchEntries(p.id).first;
    expect(e.first.kind, PartyEntryKind.credit); // নতুন তারিখ আগে
    final pay = e.firstWhere((x) => x.kind == PartyEntryKind.payment);
    expect(pay.createdAt.day, 3);
    final cash = await db.select(db.cashEntries).get();
    expect(cash.single.createdAt.day, 3);
    expect((await repo.watchAll(PartyKind.customer).first).single.balancePaisa,
        45000);
  });

  test('ছবির ঘর সহ ব্যাকআপ-পুনরুদ্ধার পথ ঠিক থাকে (নতুন ঘরসহ টেবিল)', () async {
    final p = await rahim(opening: 0);
    await repo.recordCredit(p.id, amountPaisa: 700, photoPath: '/a/b.jpg');
    final rows = await db.customSelect(
        'SELECT photo_path FROM party_entries').get();
    expect(rows.single.read<String>('photo_path'), '/a/b.jpg');
  });
}
