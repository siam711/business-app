import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/network_error.dart';
import '../../../core/storage/local_cache.dart';
import '../domain/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);
  final GoTrueClient _auth;

  @override
  String? get currentUserId {
    final id = _auth.currentUser?.id;
    if (id != null) {
      LocalCache.write(_uidKey, id);
      return id;
    }
    // ইন্টারনেট না থাকলে সেশন নতুন করা যায় না; তখন ফোনে রাখা আইডি দিয়ে অফলাইনে চলে।
    return LocalCache.read(_uidKey);
  }

  static const _uidKey = 'uid';

  @override
  Stream<String?> userIdChanges() => _auth.onAuthStateChange
      .where((e) => e.event == AuthChangeEvent.signedOut || e.session != null)
      .map((e) {
    final id = e.session?.user.id;
    if (id == null) {
      LocalCache.delete(_uidKey);
    } else {
      LocalCache.write(_uidKey, id);
    }
    return id;
  });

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
      throw translateAuthError(e);
    }
  }

  @override
  Future<void> verifySignUpCode({required String email, required String code}) async {
    try {
      await _auth.verifyOTP(
          email: email.trim().toLowerCase(), token: code, type: OtpType.signup);
    } catch (e) {
      throw translateAuthError(e);
    }
  }

  @override
  Future<void> resendSignUpCode(String email) async {
    try {
      await _auth.resend(type: OtpType.signup, email: email.trim().toLowerCase());
    } catch (e) {
      throw translateAuthError(e);
    }
  }

  @override
  Future<void> verifyPassword(String password) async {
    final email = _auth.currentUser?.email;
    if (email == null) {
      throw const AppException('অ্যাকাউন্টের তথ্য পাওয়া যায়নি। আবার লগইন করুন।');
    }
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } catch (e) {
      throw translateAuthError(e);
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } catch (e) {
      throw translateAuthError(e);
    }
  }

  @override
  Future<void> signOut() async {
    LocalCache.delete(_uidKey);
    LocalCache.delete('business');
    LocalCache.delete('business_selected');
    await _auth.signOut();
  }

  @override
  Future<void> sendResetCode(String email) async {
    try {
      await _auth.resetPasswordForEmail(email.trim().toLowerCase());
    } catch (e) {
      throw translateAuthError(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _auth.verifyOTP(
          email: email.trim().toLowerCase(),
          token: code,
          type: OtpType.recovery);
    } catch (e) {
      throw translateAuthError(e);
    }
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      // নতুন পাসওয়ার্ড আগেরটার সমান হলে ফল একই: এই পাসওয়ার্ডেই লগইন চলবে।
      if (isSamePasswordError(e)) return;
      await _auth.signOut();
      throw translateAuthError(e, afterCodeUsed: true);
    }
  }
}

bool isSamePasswordError(Object e) =>
    e is AuthException && e.code == 'same_password';

/// Supabase-এর ত্রুটিকে বাংলা বার্তায় বদলায়। [afterCodeUsed] সত্য হলে কোডটি আগেই খরচ হয়ে গেছে।
AppException translateAuthError(Object e, {bool afterCodeUsed = false}) {
  if (isNetworkError(e)) {
    return const AppException('ইন্টারনেট নেই। লগইন বা অ্যাকাউন্ট খুলতে প্রথমবার ইন্টারনেট লাগে। সংযোগ দেখে আবার চেষ্টা করুন।');
  }
  if (e is AuthException) {
    final code = e.code ?? '';
    final m = e.message.toLowerCase();
    if (code == 'otp_expired' || m.contains('token has expired')) {
      return const AppException(
          'কোডটি ভুল, মেয়াদ শেষ, বা আগেই ব্যবহার হয়েছে। "আবার কোড পাঠান" চেপে নতুন কোড নিন।');
    }
    if (code == 'same_password') {
      return const AppException('নতুন পাসওয়ার্ড আগেরটার থেকে আলাদা হতে হবে।');
    }
    if (code == 'weak_password') {
      return const AppException(
          'পাসওয়ার্ডটি দুর্বল। আরও লম্বা বা জটিল পাসওয়ার্ড দিন।');
    }
    if (code == 'over_email_send_rate_limit' || code == 'over_request_rate_limit' ||
        m.contains('rate limit') || m.contains('too many')) {
      return const AppException('অনেকবার চেষ্টা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।');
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
    if (code == 'email_not_confirmed' || m.contains('not confirmed')) {
      return const EmailNotConfirmedException();
    }
    if (m.contains('confirm')) {
      return const AppException('আগে ইমেইলে পাঠানো কোড বসিয়ে যাচাই করুন।');
    }
  }
  if (afterCodeUsed) {
    return const AppException(
        'পাসওয়ার্ড বদলানো যায়নি এবং ওই কোড আর কাজ করবে না। নতুন কোড নিয়ে আবার চেষ্টা করুন।');
  }
  return const AppException('কাজটি করা যায়নি। আবার চেষ্টা করুন।');
}
