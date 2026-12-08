import 'package:business_app/features/calculator/domain/calc_engine.dart';
import 'package:flutter_test/flutter_test.dart';

CalcEngine _typed(String keys) {
  final c = CalcEngine();
  for (final k in keys.split(' ')) {
    c.press(k);
  }
  return c;
}

void main() {
  test('যোগ-বিয়োগ-গুণ-ভাগ ও অগ্রাধিকার', () {
    expect(_typed('2 + 3 × 4').result, '14');
    expect(_typed('1 0 ÷ 4').result, '2.5');
    expect(_typed('1 0 0 - 2 5').result, '75');
  });

  test('শতাংশ', () {
    expect(_typed('5 0 %').result, '0.5');
    expect(_typed('2 0 0 × 1 0 %').result, '20');
  });

  test('দশমিক ও ডাবল-জিরো', () {
    expect(_typed('1 . 5 + 2 . 2 5').result, '3.75');
    expect(_typed('5 00').result, '500');
    final c = _typed('1 . 2 .');
    expect(c.input, '1.2'); // দ্বিতীয় দশমিক বিন্দু নেয় না
  });

  test('শূন্য দিয়ে ভাগ ভুল, ফল নেই', () {
    expect(_typed('5 ÷ 0').result, isNull);
  });

  test('শেষে অপারেটর থাকলে বাদ দিয়ে হিসাব, অপারেটর বদলানো যায়', () {
    expect(_typed('5 + ').result, '5');
    expect(_typed('5 + ×').input, '5×');
  });

  test('শুরুতে অপারেটর নেয় না, ঋণাত্মক সংখ্যা চলে', () {
    expect(_typed('×').input, '');
    expect(_typed('- 5 + 8').result, '3');
  });

  test('= চাপলে ফল ইনপুটে বসে; C ও ⌫ কাজ করে', () {
    final c = _typed('2 + 2 =');
    expect(c.input, '4');
    c.press('⌫');
    expect(c.input, '');
    c.press('9');
    c.press('C');
    expect(c.input, '');
  });
}
