export '../../../core/errors/app_exception.dart';

/// লগইনের চুক্তি। UI শুধু এটি চেনে, Supabase নয়।
abstract interface class AuthRepository {
  String? get currentUserId;
  Stream<String?> userIdChanges();

  /// নতুন অ্যাকাউন্ট খোলে। সরাসরি লগইন হয়ে গেলে true, ইমেইল নিশ্চিতকরণ লাগলে false।
  Future<bool> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  });
  /// নতুন অ্যাকাউন্টের ইমেইলে পাঠানো কোড যাচাই করে। সফল হলে লগইন হয়ে যায়।
  Future<void> verifySignUpCode({required String email, required String code});

  /// যাচাইয়ের কোড আবার পাঠায়।
  Future<void> resendSignUpCode(String email);

  /// বর্তমান অ্যাকাউন্টের পাসওয়ার্ড ঠিক কি না যাচাই করে (ভুল হলে ত্রুটি ছোড়ে)।
  Future<void> verifyPassword(String password);

  Future<void> signIn({required String email, required String password});
  Future<void> signOut();

  /// ইমেইলে পাসওয়ার্ড রিসেটের কোড পাঠায়।
  Future<void> sendResetCode(String email);

  /// কোড যাচাই করে নতুন পাসওয়ার্ড বসায়। সফল হলে ব্যবহারকারী লগইন অবস্থায় থাকে।
  /// পাসওয়ার্ড বসাতে ব্যর্থ হলে লগআউট করে ত্রুটি ছোড়ে, যাতে অর্ধেক-করা অবস্থায় না থাকে।
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}
