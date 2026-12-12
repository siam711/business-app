/// ব্যবহারকারীকে দেখানোর উপযোগী বাংলা বার্তাসহ ত্রুটি।
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// সাইন-ইনে: ইমেইল এখনো যাচাই হয়নি (কোড বসানো বাকি)।
class EmailNotConfirmedException extends AppException {
  const EmailNotConfirmedException()
      : super('আপনার ইমেইল এখনো যাচাই হয়নি। ইমেইলে পাঠানো কোড বসান।');
}
