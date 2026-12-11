import 'dart:async';

import 'package:business_app/core/errors/app_exception.dart';
import 'package:business_app/features/parties/domain/party.dart';
import 'package:business_app/features/parties/domain/party_repository.dart';

class _Rec {
  _Rec(this.id, this.kind, this.name, this.phone, this.address);
  final String id;
  final PartyKind kind;
  String name;
  String? phone;
  String? address;
  bool archived = false;
  String? photo;
  final entries = <PartyEntry>[];
  int get balance => entries.fold(0, (a, e) => a + e.deltaPaisa);
}

/// UI পরীক্ষার জন্য মেমরির নকল। আসল নিয়মের পরীক্ষা Drift রিপোজিটরিতে।
class FakePartyRepository implements PartyRepository {
  final _recs = <_Rec>[];
  final _tick = StreamController<void>.broadcast();
  var _n = 0;

  int get count => _recs.where((r) => !r.archived).length;

  List<Party> _snap(PartyKind kind) => [
        for (final r in _recs.where((r) => !r.archived && r.kind == kind))
          Party(
            id: r.id,
            kind: r.kind,
            name: r.name,
            phone: r.phone,
            address: r.address,
            balancePaisa: r.balance,
            photoPath: r.photo,
          ),
      ];

  @override
  Stream<List<Party>> watchAll(PartyKind kind) async* {
    yield _snap(kind);
    await for (final _ in _tick.stream) {
      yield _snap(kind);
    }
  }

  _Rec _find(String id) => _recs.firstWhere((r) => r.id == id);

  void _add(_Rec r, PartyEntryKind k, int delta, String? note,
      {DateTime? at}) {
    r.entries.insert(
      0,
      PartyEntry(
          id: 'e${_n++}',
          kind: k,
          deltaPaisa: delta,
          note: note,
          createdAt: at ?? DateTime(2026, 12, 7, 10, _n)),
    );
  }

  @override
  Future<Party> add({
    required PartyKind kind,
    required String name,
    String? phone,
    String? address,
    required int openingBalancePaisa,
  }) async {
    final r = _Rec('p${_n++}', kind, name.trim(), phone, address);
    _recs.add(r);
    if (openingBalancePaisa > 0) {
      _add(r, PartyEntryKind.opening, openingBalancePaisa, null);
    }
    _tick.add(null);
    return Party(
        id: r.id,
        kind: kind,
        name: r.name,
        phone: phone,
        address: address,
        balancePaisa: openingBalancePaisa);
  }

  @override
  Future<void> update(String id,
      {required String name, String? phone, String? address}) async {
    final r = _find(id);
    r.name = name.trim();
    r.phone = phone;
    r.address = address;
    _tick.add(null);
  }

  @override
  Future<void> recordPayment(String id,
      {required int amountPaisa,
      String? note,
      DateTime? at}) async {
    final r = _find(id);
    if (amountPaisa > r.balance) {
      throw const AppException('বাকির চেয়ে বেশি টাকা লেখা যাবে না।');
    }
    _add(r, PartyEntryKind.payment, -amountPaisa, note,
        at: at);
    _tick.add(null);
  }

  @override
  Future<void> recordCredit(String id,
      {required int amountPaisa,
      String? note,
      DateTime? at}) async {
    _add(_find(id), PartyEntryKind.credit, amountPaisa, note,
        at: at);
    _tick.add(null);
  }

  @override
  Future<void> adjust(String id,
      {required int deltaPaisa, required String reason}) async {
    _add(_find(id), PartyEntryKind.adjustment, deltaPaisa, reason);
    _tick.add(null);
  }

  @override
  Future<void> setPhoto(String id, String? path) async {
    _find(id).photo = path;
    _tick.add(null);
  }

  @override
  Future<void> archive(String id) async {
    _find(id).archived = true;
    _tick.add(null);
  }

  @override
  Stream<List<PartyEntry>> watchEntries(String id) async* {
    yield List.of(_find(id).entries);
    await for (final _ in _tick.stream) {
      yield List.of(_find(id).entries);
    }
  }
}
