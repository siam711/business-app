import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/local_cache.dart';
import 'amol_data.dart';
import 'amol_repository.dart';

/// অ্যাডমিনের যোগ করা চালু আমল। নেট না থাকলে ফোনে রাখা শেষ কপি; তাও না থাকলে খালি।
final remoteAmolsProvider = FutureProvider<List<Amol>>((ref) async {
  try {
    final list = await ref.watch(amolRepositoryProvider).fetchActive().timeout(const Duration(seconds: 4));
    LocalCache.write('amols', jsonEncode([for (final a in list) a.toJson()]));
    return list;
  } catch (_) {
    try {
      final raw = LocalCache.read('amols');
      if (raw == null) return const [];
      return [
        for (final j in jsonDecode(raw) as List)
          Amol.fromJson(Map<String, dynamic>.from(j as Map))
      ];
    } catch (_) {
      return const [];
    }
  }
});

/// অ্যাপের নিজস্ব আমল + অ্যাডমিনের যোগ করাগুলো, ভাগ অনুযায়ী।
final amolSectionsProvider = Provider<List<(String, List<Amol>)>>((ref) {
  final remote = ref.watch(remoteAmolsProvider).valueOrNull ?? const <Amol>[];
  final out = <(String, List<Amol>)>[
    for (final s in amolSections) (s.$1, [...s.$2]),
  ];
  for (final a in remote) {
    final i = out.indexWhere((s) => s.$1 == a.section);
    if (i >= 0) {
      out[i].$2.add(a);
    } else {
      out.add((a.section, [a]));
    }
  }
  return out;
});

String amolDateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// আজকের আমল: অ্যাডমিন আজকের তারিখে কিছু ঠিক করে থাকলে সেটা, নইলে দিনের হিসাবে ঘুরে ঘুরে।
Amol todaysAmolFrom(DateTime now, List<(String, List<Amol>)> sections) {
  final all = [for (final s in sections) ...s.$2];
  final key = amolDateKey(now);
  for (final a in all) {
    if (a.showOn == key) return a;
  }
  final rot = [
    for (final a in all)
      if (a.arabic != null && a.bangla != null) a
  ];
  final day = now.difference(DateTime(now.year)).inDays;
  return rot[day % rot.length];
}
