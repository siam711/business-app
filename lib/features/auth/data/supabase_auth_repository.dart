import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);
  final GoTrueClient _auth;

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  Stream<String?> userIdChanges() =>
      _auth.onAuthStateChange.map((e) => e.session?.user.id);

  @override
  Future<bool> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName, 'phone': phone},
      );
      return res.session != null;
    } catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendResetCode(String email) async {
    try {
      await _auth.resetPasswordForEmail(email);
    } catch (e) {
      throw _translate(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _auth.verifyOTP(email: email, token: code, type: OtpType.recovery);
    } catch (e) {
      throw _translate(e);
    }
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      await _auth.signOut();
      throw _translate(e);
    }
  }

  AppException _translate(Object e) {
    if (e is SocketException) {
      return const AppException('ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।');
    }
    if (e is AuthException) {
      final m = e.message.toLowerCase();
      if (m.contains('token') && (m.contains('expired') || m.contains('invalid'))) {
        return const AppException('কোডটি ভুল বা মেয়াদ শেষ। নতুন কোড নিন।');
      }
      if (m.contains('same password')) {
        return const AppException('নতুন পাসওয়ার্ড আগেরটার থেকে আলাদা হতে হবে।');
      }
      if (m.contains('invalid login')) {
        return const AppException('ইমেইল বা পাসওয়ার্ড ভুল।');
      }
      if (m.contains('database error')) {
        return const AppException(
            'এই মোবাইল নম্বর দিয়ে আগেই অ্যাকাউন্ট খোলা হয়েছে।');
      }
      if (m.contains('already registered') || m.contains('already been')) {
        return const AppException('এই ইমেইলে আগেই অ্যাকাউন্ট আছে। লগইন করুন।');
      }
      if (m.contains('password')) {
        return const AppException('পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে।');
      }
      if (m.contains('rate limit') || m.contains('too many')) {
        return const AppException('অনেকবার চেষ্টা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।');
      }
      if (m.contains('confirm')) {
        return const AppException('আগে ইমেইলে পাঠানো লিংকে নিশ্চিত করুন।');
      }
    }
    return const AppException('কাজটি করা যায়নি। আবার চেষ্টা করুন।');
  }
}
