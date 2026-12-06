import 'package:business_app/features/auth/presentation/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ইমেইল', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('abc'), isNotNull);
    expect(validateEmail('a@b'), isNotNull);
    expect(validateEmail(' a@b.com '), isNull);
  });

  test('পাসওয়ার্ড', () {
    expect(validatePassword('12345'), isNotNull);
    expect(validatePassword('123456'), isNull);
  });

  test('নাম', () {
    expect(validateName('  '), isNotNull);
    expect(validateName('আলী'), isNull);
  });

  test('মোবাইল নম্বর', () {
    expect(validatePhone(''), isNotNull);
    expect(validatePhone('12345'), isNotNull);
    expect(validatePhone('01012345678'), isNotNull); // 010 চালু নয়
    expect(validatePhone('01712345678'), isNull);
    expect(validatePhone('০১৭১২৩৪৫৬৭৮'), isNull);
    expect(validatePhone('+8801712345678'), isNull);
    expect(validatePhone('01712-345678'), isNull);
  });

  test('নম্বর একই রূপে আসে', () {
    expect(normalizePhone('+৮৮০১৭১২৩৪৫৬৭৮'), '01712345678');
    expect(normalizePhone('01712 345 678'), '01712345678');
    expect(normalizePhone('8801712345678'), '01712345678');
  });
}
