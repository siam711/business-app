import 'package:business_app/core/money/money_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('টাকা থেকে পয়সা', () {
    expect(parseTakaToPaisa('120'), 12000);
    expect(parseTakaToPaisa('120.5'), 12050);
    expect(parseTakaToPaisa('১২০.৫০'), 12050);
    expect(parseTakaToPaisa('0.05'), 5);
    expect(parseTakaToPaisa('১,২৩৪'), 123400);
    expect(parseTakaToPaisa(''), isNull);
    expect(parseTakaToPaisa('abc'), isNull);
    expect(parseTakaToPaisa('1.234'), isNull); // পয়সার পরে আর ভাগ নেই
    expect(parseTakaToPaisa('-5'), isNull);
    expect(parseTakaToPaisa('1.'), isNull);
  });

  test('পরিমাণ', () {
    expect(parseQuantityToMilli('10'), 10000);
    expect(parseQuantityToMilli('০.৫'), 500);
    expect(parseQuantityToMilli('2.125'), 2125);
    expect(parseQuantityToMilli('2.1255'), isNull);
    expect(parseQuantityToMilli('x'), isNull);
  });

  test('পরিমাণ দেখানো', () {
    expect(formatQuantity(10000), '১০');
    expect(formatQuantity(10500), '১০.৫');
    expect(formatQuantity(125), '০.১২৫');
    expect(formatQuantity(-3000), '-৩');
    expect(formatQuantity(0), '০');
  });
}
