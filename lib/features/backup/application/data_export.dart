import 'dart:convert';
import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/app_database.dart';
import 'package:drift/drift.dart' show OrderingTerm;

import '../../parties/domain/party.dart';

String _csv(List<Object?> cells) => cells.map((c) {
      final s = c == null ? '' : '$c';
      return s.contains(RegExp(r'[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
    }).join(',');

/// টাকা (পয়সা থেকে), Excel-এ যোগফল করা যায় এমন সংখ্যা।
String _taka(int paisa) => (paisa / 100).toStringAsFixed(2);

String _date(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final l = d.toLocal();
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

/// এই ব্যবসার পুরো হিসাব Excel-এ খোলা যায় এমন CSV ফাইলের লেখায় বানায় (ফাইলের নাম → লেখা)।
/// বাংলা ঠিক রাখতে ফাইলের শুরুতে UTF-8 BOM থাকে।
Future<Map<String, String>> buildExportCsvs(AppDatabase db, String businessId) async {
  final parties = await (db.select(db.parties)..where((p) => p.businessId.equals(businessId))).get();
  final entries = await (db.select(db.partyEntries)
        ..where((e) => e.businessId.equals(businessId))
        ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
      .get();
  final byId = {for (final p in parties) p.id: p};
  final balance = <String, int>{};
  for (final e in entries) {
    balance[e.partyId] = (balance[e.partyId] ?? 0) + e.deltaPaisa;
  }

  String partiesCsv(PartyKind kind) {
    final rows = [
      _csv(['নাম', 'ফোন', 'ঠিকানা', '${kind.balanceLabel} (টাকা)', 'তালিকা থেকে সরানো']),
      for (final p in parties.where((p) => p.kind == kind.code))
        _csv([p.name, p.phone, p.address, _taka(balance[p.id] ?? 0), p.archivedAt != null ? 'হ্যাঁ' : '']),
    ];
    return rows.join('\n');
  }

  String kindLabel(String code) => PartyEntryKind.values
      .firstWhere((k) => k.code == code, orElse: () => PartyEntryKind.adjustment)
      .label;

  final ledger = [
    _csv(['তারিখ', 'কাস্টমার/সাপ্লায়ার', 'ধরন', 'পরিমাণ (টাকা)', 'বিবরণ']),
    for (final e in entries)
      _csv([_date(e.createdAt), byId[e.partyId]?.name, kindLabel(e.kind), _taka(e.deltaPaisa), e.note]),
  ].join('\n');

  final sales = await (db.select(db.sales)
        ..where((s) => s.businessId.equals(businessId))
        ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]))
      .get();
  final salesCsv = [
    _csv(['তারিখ', 'কাস্টমার', 'মোট (টাকা)', 'নগদ পেয়েছি (টাকা)', 'অবস্থা', 'বিবরণ']),
    for (final s in sales)
      _csv([_date(s.createdAt), s.partyId == null ? 'নগদ' : byId[s.partyId]?.name,
        _taka(s.totalPaisa), _taka(s.paidPaisa), s.status, s.note]),
  ].join('\n');

  final purchases = await (db.select(db.purchases)
        ..where((s) => s.businessId.equals(businessId))
        ..orderBy([(s) => OrderingTerm.asc(s.createdAt)]))
      .get();
  final purchasesCsv = [
    _csv(['তারিখ', 'সাপ্লায়ার', 'মোট (টাকা)', 'নগদ দিয়েছি (টাকা)', 'অবস্থা', 'বিবরণ']),
    for (final s in purchases)
      _csv([_date(s.createdAt), s.partyId == null ? 'নগদ' : byId[s.partyId]?.name,
        _taka(s.totalPaisa), _taka(s.paidPaisa), s.status, s.note]),
  ].join('\n');

  final cash = await (db.select(db.cashEntries)
        ..where((c) => c.businessId.equals(businessId))
        ..orderBy([(c) => OrderingTerm.asc(c.createdAt)]))
      .get();
  final cashCsv = [
    _csv(['তারিখ', 'ধরন', 'পরিমাণ (টাকা)', 'বিভাগ', 'বিবরণ']),
    for (final c in cash) _csv([_date(c.createdAt), c.kind, _taka(c.deltaPaisa), c.category, c.note]),
  ].join('\n');

  final products = await (db.select(db.products)..where((p) => p.businessId.equals(businessId))).get();
  final moves = await (db.select(db.stockMovements)..where((m) => m.businessId.equals(businessId))).get();
  final stock = <String, int>{};
  for (final m in moves) {
    stock[m.productId] = (stock[m.productId] ?? 0) + m.deltaMilli;
  }
  final productsCsv = [
    _csv(['পণ্য', 'একক', 'বিক্রয়মূল্য (টাকা)', 'ক্রয়মূল্য (টাকা)', 'স্টক', 'তালিকা থেকে সরানো']),
    for (final p in products)
      _csv([p.name, p.unit, _taka(p.salePricePaisa), _taka(p.costPricePaisa),
        ((stock[p.id] ?? 0) / 1000).toStringAsFixed(3), p.archivedAt != null ? 'হ্যাঁ' : '']),
  ].join('\n');

  return {
    'কাস্টমার.csv': partiesCsv(PartyKind.customer),
    'সাপ্লায়ার.csv': partiesCsv(PartyKind.supplier),
    'বাকির-খাতা.csv': ledger,
    'বিক্রি.csv': salesCsv,
    'কেনা.csv': purchasesCsv,
    'নগদ-খাতা.csv': cashCsv,
    'পণ্য.csv': productsCsv,
  };
}

/// ফাইলগুলো বানিয়ে শেয়ার-শিট খোলে (গ্রাহক Drive, WhatsApp বা ফাইলে রাখতে পারেন)।
Future<void> shareExport(AppDatabase db, String businessId) async {
  final csvs = await buildExportCsvs(db, businessId);
  final dir = await getTemporaryDirectory();
  final files = <XFile>[];
  for (final e in csvs.entries) {
    final f = File('${dir.path}/Khatazo-${e.key}');
    await f.writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(e.value)]);
    files.add(XFile(f.path, mimeType: 'text/csv'));
  }
  await Share.shareXFiles(files, subject: 'Khatazo হিসাবের কপি');
}
