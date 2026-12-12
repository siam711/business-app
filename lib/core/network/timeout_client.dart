import 'package:http/http.dart' as http;

/// নেট ধীর বা আটকে থাকলে অনন্তকাল না ঝুলে কিছুক্ষণ পর ব্যর্থ হয়, যাতে অ্যাপ অফলাইন মোডে চলে।
/// ব্যাকআপের ফাইল আপলোড/ডাউনলোড (storage) বড় হয় বলে সেগুলোর সময় বেশি।
class TimeoutClient extends http.BaseClient {
  TimeoutClient([http.Client? inner,
      this.normal = const Duration(seconds: 15),
      this.storage = const Duration(minutes: 3)])
      : _inner = inner ?? http.Client();
  final http.Client _inner;
  final Duration normal;
  final Duration storage;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final limit = request.url.path.contains('/storage/') ? storage : normal;
    return _inner.send(request).timeout(limit);
  }

  @override
  void close() => _inner.close();
}
