import 'package:business_app/features/amol/amol_data.dart';
import 'package:business_app/features/amol/amol_screen.dart';
import 'package:business_app/features/amol/todays_amol_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('প্রতিটি আমলে সূত্র ও অর্থ আছে', () {
    for (final s in amolSections) {
      for (final a in s.$2) {
        expect(a.source.trim(), isNotEmpty, reason: a.title);
        expect(a.meaning.trim(), isNotEmpty, reason: a.title);
      }
    }
  });

  testWidgets('পাতা খোলে, দোয়া ও সূত্র দেখায়', (t) async {
    await t.pumpWidget(const MaterialApp(home: AmolScreen()));
    expect(find.text('ব্যবসায় বরকতের আমল'), findsOneWidget);
    expect(find.text('হালাল রিযিকের দোয়া'), findsOneWidget);
    expect(find.text('সূত্র: তিরমিজি'), findsWidgets);
    expect(find.byKey(const Key('arabic')), findsWidgets);
  });

  test('আরবি থাকলেই বাংলা উচ্চারণ আছে', () {
    for (final s in amolSections) {
      for (final a in s.$2) {
        if (a.arabic != null) expect(a.bangla, isNotNull, reason: a.title);
      }
    }
  });

  test('আজকের আমল প্রতিদিন বদলায়', () {
    final a = todaysAmol(DateTime(2026, 12, 13));
    final b = todaysAmol(DateTime(2026, 12, 14));
    expect(a.title, isNot(b.title));
    expect(a.arabic, isNotNull);
  });

  testWidgets('হোম কার্ডে আরবি ও উচ্চারণ দেখায়', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: TodaysAmolCard(now: DateTime(2026, 12, 13)))));
    expect(find.text('আজকের আমল'), findsOneWidget);
    expect(find.text(todaysAmol(DateTime(2026, 12, 13)).bangla!), findsOneWidget);
    expect(find.text(todaysAmol(DateTime(2026, 12, 13)).arabic!), findsOneWidget);
  });
}
