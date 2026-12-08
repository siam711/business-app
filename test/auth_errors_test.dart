import 'package:business_app/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('একই পাসওয়ার্ড ত্রুটি চেনা যায়', () {
    expect(
        isSamePasswordError(const AuthException(
            'New password should be different from the old password.',
            code: 'same_password')),
        isTrue);
    expect(
        isSamePasswordError(
            const AuthException('x', code: 'otp_expired')),
        isFalse);
    expect(isSamePasswordError(Exception('x')), isFalse);
  });

  test('কোডের মেয়াদ/ভুল বাংলায় বলে', () {
    final e = translateAuthError(const AuthException(
        'token has expired or is invalid',
        code: 'otp_expired'));
    expect(e.message, contains('কোডটি ভুল'));
    expect(e.message, contains('আবার কোড পাঠান'));
  });

  test('একই পাসওয়ার্ড ও দুর্বল পাসওয়ার্ডের আলাদা বার্তা', () {
    expect(
        translateAuthError(
                const AuthException('New password should be different', code: 'same_password'))
            .message,
        contains('আলাদা হতে হবে'));
    expect(
        translateAuthError(const AuthException('Password is weak', code: 'weak_password'))
            .message,
        contains('দুর্বল'));
  });

  test('অচেনা ত্রুটি, কোড খরচ হয়ে গেলে আলাদা বার্তা', () {
    expect(translateAuthError(Exception('?')).message, 'কাজটি করা যায়নি। আবার চেষ্টা করুন।');
    expect(translateAuthError(Exception('?'), afterCodeUsed: true).message,
        contains('নতুন কোড নিয়ে'));
  });

  test('আগের মেসেজগুলো ঠিক আছে', () {
    expect(translateAuthError(const AuthException('Invalid login credentials')).message,
        'ইমেইল বা পাসওয়ার্ড ভুল।');
    expect(translateAuthError(const AuthException('User already registered')).message,
        contains('আগেই অ্যাকাউন্ট আছে'));
  });
}
