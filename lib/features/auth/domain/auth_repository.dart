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
  Future<void> signIn({required String email, required String password});
  Future<void> signOut();
}

/// ব্যবহারকারীকে দেখানোর উপযোগী বাংলা বার্তাসহ ত্রুটি।
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}
