import 'package:business_app/core/money/money_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('বাংলা অঙ্ক', () => expect(toBanglaDigits('2026'), '২০২৬'));

  test('টাকার লেখা', () {
    expect(formatTaka(0), '৳০.০০');
    expect(formatTaka(5), '৳০.০৫');
    expect(formatTaka(99900), '৳৯৯৯.০০');
    expect(formatTaka(100000), '৳১,০০০.০০');
    expect(formatTaka(1234567890), '৳১,২৩,৪৫,৬৭৮.৯০');
    expect(formatTaka(-15050), '-৳১৫০.৫০');
  });
}
