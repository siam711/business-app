import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../cash/data/cash_tables.dart';
import '../domain/party.dart';
import '../domain/party_repository.dart';

class DriftPartyRepository implements PartyRepository {
  DriftPartyRepository(this._db, this._businessId, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final String _businessId;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Party _toDomain(PartyRow r, int balance, [DateTime? last]) => Party(
        id: r.id,
        kind: PartyKind.fromCode(r.kind),
        name: r.name,
        phone: r.phone,
        address: r.address,
        balancePaisa: balance,
        lastActivityAt: last ?? r.createdAt,
        photoPath: r.photoPath,
      );

  @override
  Stream<List<Party>> watchAll(PartyKind kind) {
    final sum = _db.partyEntries.deltaPaisa.sum();
    final last = _db.partyEntries.createdAt.max();
    final query = _db.select(_db.parties).join([
      leftOuterJoin(
        _db.partyEntries,
        _db.partyEntries.partyId.equalsExp(_db.parties.id),
      ),
    ])
      ..addColumns([sum, last])
      ..where(_db.parties.businessId.equals(_businessId) &
          _db.parties.kind.equals(kind.code) &
          _db.parties.archivedAt.isNull())
      ..groupBy([_db.parties.id])
      ..orderBy([OrderingTerm.asc(_db.parties.name)]);
    return query.watch().map((rows) => [
          for (final r in rows)
            _toDomain(r.readTable(_db.parties), r.read(sum) ?? 0, r.read(last)),
        ]);
  }

  Future<PartyRow> _require(String id) async {
    final row = await (_db.select(_db.parties)
          ..where((t) =>
              t.id.equals(id) &
              t.businessId.equals(_businessId) &
              t.archivedAt.isNull()))
        .getSingleOrNull();
    if (row == null) throw const AppException('হিসাবটি পাওয়া যায়নি।');
    return row;
  }

  Future<int> _balanceOf(String id) async {
    final sum = _db.partyEntries.deltaPaisa.sum();
    final q = _db.selectOnly(_db.partyEntries)
      ..addColumns([sum])
      ..where(_db.partyEntries.partyId.equals(id) &
          _db.partyEntries.businessId.equals(_businessId));
    return (await q.getSingle()).read(sum) ?? 0;
  }

  Future<void> _insertEntry(
    String partyId,
    PartyEntryKind kind,
    int delta,
    String? note,
    DateTime at,
  ) =>
      _db.into(_db.partyEntries).insert(PartyEntriesCompanion.insert(
            id: _uuid.v4(),
            businessId: _businessId,
            partyId: partyId,
            kind: kind.code,
            deltaPaisa: delta,
            note: Value(note),
            createdAt: at,
          ));

  /// ভবিষ্যতের তারিখ বাদ। নির্বাচিত দিনের সাথে এখনকার সময় জুড়ে দেয় (ক্রম ঠিক রাখতে)।
  DateTime _when(DateTime? chosen) {
    final now = _now();
    if (chosen == null) return now;
    final day = DateTime(chosen.year, chosen.month, chosen.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day.isAfter(today)) {
      throw const AppException('ভবিষ্যতের তারিখ দেওয়া যাবে না।');
    }
    if (day == today) return now;
    return DateTime(day.year, day.month, day.day, now.hour, now.minute, now.second);
  }

  void _validateName(String name, PartyKind kind) {
    if (name.trim().isEmpty) {
      throw AppException('${kind.label}ের নাম লিখুন।');
    }
  }

  @override
  Future<Party> add({
    required PartyKind kind,
    required String name,
    String? phone,
    String? address,
    required int openingBalancePaisa,
  }) async {
    _validateName(name, kind);
    if (openingBalancePaisa < 0) {
      throw const AppException('শুরুর বাকি ঋণাত্মক হতে পারে না।');
    }
    final id = _uuid.v4();
    final at = _now();
    await _db.transaction(() async {
      await _db.into(_db.parties).insert(PartiesCompanion.insert(
            id: id,
            businessId: _businessId,
            kind: kind.code,
            name: name.trim(),
            phone: Value(_clean(phone)),
            address: Value(_clean(address)),
            createdAt: at,
            updatedAt: at,
          ));
      if (openingBalancePaisa > 0) {
        await _insertEntry(
            id, PartyEntryKind.opening, openingBalancePaisa, null, at);
      }
    });
    return Party(
      id: id,
      kind: kind,
      name: name.trim(),
      phone: _clean(phone),
      address: _clean(address),
      balancePaisa: openingBalancePaisa,
    );
  }

  @override
  Future<void> update(String id,
      {required String name, String? phone, String? address}) async {
    final row = await _require(id);
    _validateName(name, PartyKind.fromCode(row.kind));
    await (_db.update(_db.parties)..where((t) => t.id.equals(id))).write(
      PartiesCompanion(
        name: Value(name.trim()),
        phone: Value(_clean(phone)),
        address: Value(_clean(address)),
        updatedAt: Value(_now()),
      ),
    );
  }

  @override
  Future<void> recordPayment(String id,
      {required int amountPaisa,
      String? note,
      DateTime? at}) async {
    if (amountPaisa <= 0) {
      throw const AppException('টাকার অঙ্ক শূন্যের বেশি হতে হবে।');
    }
    final when = _when(at);
    await _db.transaction(() async {
      final party = await _require(id);
      final balance = await _balanceOf(id);
      if (amountPaisa > balance) {
        throw const AppException('বাকির চেয়ে বেশি টাকা লেখা যাবে না।');
      }
      await _insertEntry(
          id, PartyEntryKind.payment, -amountPaisa, _clean(note), when);
      // কাস্টমার দিলে নগদ বাড়ে; সাপ্লায়ারকে দিলে নগদ কমে।
      final isCustomer = party.kind == PartyKind.customer.code;
      await _db.into(_db.cashEntries).insert(CashEntriesCompanion.insert(
            id: _uuid.v4(),
            businessId: _businessId,
            kind: isCustomer
                ? CashKinds.customerPayment
                : CashKinds.supplierPayment,
            deltaPaisa: isCustomer ? amountPaisa : -amountPaisa,
            refId: Value(id),
            createdAt: when,
          ));
    });
  }

  @override
  Future<void> recordCredit(String id,
      {required int amountPaisa,
      String? note,
      DateTime? at}) async {
    if (amountPaisa <= 0) {
      throw const AppException('টাকার অঙ্ক শূন্যের বেশি হতে হবে।');
    }
    final when = _when(at);
    await _db.transaction(() async {
      await _require(id);
      await _insertEntry(
          id, PartyEntryKind.credit, amountPaisa, _clean(note), when);
    });
  }

  @override
  Future<void> adjust(String id,
      {required int deltaPaisa, required String reason}) async {
    if (deltaPaisa == 0) {
      throw const AppException('পরিমাণ শূন্য হতে পারে না।');
    }
    if (reason.trim().isEmpty) {
      throw const AppException('সমন্বয়ের কারণ লিখুন।');
    }
    await _db.transaction(() async {
      await _require(id);
      final balance = await _balanceOf(id);
      if (balance + deltaPaisa < 0) {
        throw const AppException('সমন্বয়ে বাকি ঋণাত্মক হয়ে যাবে।');
      }
      await _insertEntry(id, PartyEntryKind.adjustment, deltaPaisa,
          reason.trim(), _now());
    });
  }

  @override
  Future<void> setPhoto(String id, String? path) async {
    await _require(id);
    await (_db.update(_db.parties)..where((t) => t.id.equals(id))).write(
        PartiesCompanion(photoPath: Value(path), updatedAt: Value(_now())));
  }

  @override
  Future<void> archive(String id) async {
    await _db.transaction(() async {
      await _require(id);
      if (await _balanceOf(id) != 0) {
        throw const AppException('বাকি শূন্য না হলে তালিকা থেকে সরানো যাবে না।');
      }
      final at = _now();
      await (_db.update(_db.parties)..where((t) => t.id.equals(id)))
          .write(PartiesCompanion(archivedAt: Value(at), updatedAt: Value(at)));
    });
  }

  @override
  Stream<List<PartyEntry>> watchEntries(String id) {
    final q = _db.select(_db.partyEntries)
      ..where((t) => t.partyId.equals(id) & t.businessId.equals(_businessId))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return q.watch().map((rows) => [
          for (final r in rows)
            PartyEntry(
              id: r.id,
              kind: PartyEntryKind.fromCode(r.kind),
              deltaPaisa: r.deltaPaisa,
              note: r.note,
              createdAt: r.createdAt,
            ),
        ]);
  }
}
