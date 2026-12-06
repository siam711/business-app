/// ব্যবহারকারীকে দেখানোর উপযোগী বাংলা বার্তাসহ ত্রুটি।
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}
