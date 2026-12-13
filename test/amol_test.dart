import 'package:business_app/features/amol/admin_amol_tab.dart';
import 'package:business_app/features/amol/amol_data.dart';
import 'package:business_app/features/amol/amol_providers.dart';
import 'package:business_app/features/amol/amol_repository.dart';
import 'package:business_app/features/amol/amol_screen.dart';
import 'package:business_app/features/amol/todays_amol_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAmolRepo implements AmolRepository {
  FakeAmolRepo([List<Amol>? seed]) : items = [...?seed];
  final List<Amol> items;
  bool fail = false;
  int _n = 0;

  Amol _copy(Amol a, {String? id, bool? active, Object? showOn = _keep}) => Amol(
        id: id ?? a.id,
        section: a.section,
        title: a.title,
        arabic: a.arabic,
        bangla: a.bangla,
        meaning: a.meaning,
        source: a.source,
        when: a.when,
        active: active ?? a.active,
        showOn: identical(showOn, _keep) ? a.showOn : showOn as String?,
      );
  static const _keep = Object();

  @override
  Future<List<Amol>> fetchActive() async {
    if (fail) throw Exception('offline');
    return items.where((a) => a.active).toList();
  }

  @override
  Future<List<Amol>> adminList() async => [...items];

  @override
  Future<void> save(Amol a) async {
    if (a.id == null) {
      items.add(_copy(a, id: 'n${_n++}'));
    } else {
      final i = items.indexWhere((x) => x.id == a.id);
      items[i] = _copy(a, active: items[i].active, showOn: items[i].showOn);
    }
  }

  @override
  Future<void> setActive(String id, bool active) async {
    final i = items.indexWhere((x) => x.id == id);
    items[i] = _copy(items[i], active: active);
  }

  @override
  Future<void> setDate(String id, String? date) async {
    for (var i = 0; i < items.length; i++) {
      if (date != null && items[i].showOn == date && items[i].id != id) {
        items[i] = _copy(items[i], showOn: null);
      }
    }
    final i = items.indexWhere((x) => x.id == id);
    items[i] = _copy(items[i], showOn: date);
  }

  @override
  Future<void> delete(String id) async => items.removeWhere((x) => x.id == id);
}

Widget app(Widget child, FakeAmolRepo repo) => ProviderScope(
      overrides: [amolRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  test('প্রতিটি আমলে সূত্র ও অর্থ আছে, আরবি থাকলে উচ্চারণও', () {
    for (final s in amolSections) {
      for (final a in s.$2) {
        expect(a.source.trim(), isNotEmpty, reason: a.title);
        expect(a.meaning.trim(), isNotEmpty, reason: a.title);
        if (a.arabic != null) expect(a.bangla, isNotNull, reason: a.title);
      }
    }
  });

  test('আজকের আমল প্রতিদিন বদলায়', () {
    final a = todaysAmolFrom(DateTime(2026, 12, 13), amolSections);
    final b = todaysAmolFrom(DateTime(2026, 12, 14), amolSections);
    expect(a.title, isNot(b.title));
  });

  test('অ্যাডমিন আজকের তারিখে যেটা ঠিক করেছে সেটাই আসে', () {
    const mine = Amol(
        id: 'x', title: 'আমার আমল', meaning: 'অর্থ', source: 'সূত্র', showOn: '2026-12-13');
    final sections = [...amolSections, ('দোয়া', [mine])];
    expect(todaysAmolFrom(DateTime(2026, 12, 13), sections).title, 'আমার আমল');
    expect(todaysAmolFrom(DateTime(2026, 12, 14), sections).title, isNot('আমার আমল'));
  });

  testWidgets('পাতায় অ্যাডমিনের যোগ করা আমল দেখায়', (t) async {
    final repo = FakeAmolRepo([
      const Amol(
          id: '1', section: 'অন্যান্য', title: 'নতুন শিক্ষা', meaning: 'অর্থ', source: 'ইবনু মাজাহ')
    ]);
    await t.pumpWidget(app(const AmolScreen(), repo));
    await t.pumpAndSettle();
    expect(find.text('হালাল রিযিকের দোয়া'), findsOneWidget);
    await t.scrollUntilVisible(find.text('নতুন শিক্ষা'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('নতুন শিক্ষা'), findsOneWidget);
  });

  testWidgets('নেট না থাকলে অ্যাপের নিজের আমল চলে', (t) async {
    final repo = FakeAmolRepo()..fail = true;
    await t.pumpWidget(app(const AmolScreen(), repo));
    await t.pumpAndSettle();
    expect(find.text('হালাল রিযিকের দোয়া'), findsOneWidget);
  });

  testWidgets('হোম কার্ডে আজকের জন্য ঠিক করা আমল আসে', (t) async {
    final repo = FakeAmolRepo([
      const Amol(
          id: '1',
          title: 'বিশেষ আমল',
          arabic: 'عربي',
          bangla: 'বিশেষ উচ্চারণ',
          meaning: 'অর্থ',
          source: 'সূত্র',
          showOn: '2026-12-13')
    ]);
    await t.pumpWidget(app(TodaysAmolCard(now: DateTime(2026, 12, 13)), repo));
    await t.pumpAndSettle();
    expect(find.text('আজকের আমল'), findsOneWidget);
    expect(find.text('বিশেষ উচ্চারণ'), findsOneWidget);
  });

  testWidgets('অ্যাডমিন: যোগ, বন্ধ, বদল, মোছা', (t) async {
    t.view.physicalSize = const Size(1080, 2600);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = FakeAmolRepo();
    await t.pumpWidget(app(const AdminAmolTab(), repo));
    await t.pumpAndSettle();
    expect(find.text('এখনো নিজের যোগ করা আমল নেই'), findsOneWidget);

    await t.tap(find.byKey(const Key('amolAdd')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('amolSave')));
    await t.pumpAndSettle();
    expect(find.text('শিরোনাম, অর্থ ও সূত্র লিখতেই হবে'), findsOneWidget);

    await t.enterText(find.byKey(const Key('amolTitle')), 'ইস্তিগফার');
    await t.enterText(find.byKey(const Key('amolArabic')), 'أستغفر الله');
    await t.enterText(find.byKey(const Key('amolMeaning')), 'ক্ষমা চাওয়া');
    await t.enterText(find.byKey(const Key('amolSource')), 'কুরআন');
    await t.tap(find.byKey(const Key('amolSave')));
    await t.pumpAndSettle();
    expect(find.text('আরবি দিলে বাংলা উচ্চারণও দিন'), findsOneWidget);

    await t.enterText(find.byKey(const Key('amolBangla')), 'আস্তাগফিরুল্লাহ');
    await t.tap(find.byKey(const Key('amolSave')));
    await t.pumpAndSettle();
    expect(repo.items.length, 1);
    expect(repo.items.first.bangla, 'আস্তাগফিরুল্লাহ');
    expect(find.text('ইস্তিগফার'), findsOneWidget);

    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(repo.items.first.active, false);

    await t.tap(find.byTooltip('মুছুন'));
    await t.pumpAndSettle();
    await t.tap(find.text('হ্যাঁ, মুছুন'));
    await t.pumpAndSettle();
    expect(repo.items, isEmpty);
  });
}
