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
}
