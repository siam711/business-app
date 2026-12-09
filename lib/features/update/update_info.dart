import 'dart:convert';
import 'dart:io';

/// অ্যাপ বিল্ডের নম্বর। CI বিল্ডে --dart-define দিয়ে বসে; ডেভেলপমেন্টে ০ (যাচাই বন্ধ)।
const int kBuildNumber = int.fromEnvironment('BUILD_NUMBER', defaultValue: 0);

const _releaseApi =
    'https://api.github.com/repos/siam711/business-app/releases/tags/test-latest';

class UpdateInfo {
  const UpdateInfo({required this.build, required this.url});
  final int build;
  final String url;
}

/// GitHub Release-এর JSON থেকে নতুন সংস্করণের তথ্য বের করে। না পেলে null।
UpdateInfo? parseUpdate(Map<String, dynamic> release) {
  final body = '${release['body'] ?? ''}';
  final m = RegExp(r'build=(\d+)').firstMatch(body);
  if (m == null) return null;
  final assets = release['assets'];
  String? url;
  if (assets is List && assets.isNotEmpty) {
    url = (assets.first as Map)['browser_download_url'] as String?;
  }
  url ??= release['html_url'] as String?;
  if (url == null) return null;
  return UpdateInfo(build: int.parse(m.group(1)!), url: url);
}

abstract interface class UpdateChecker {
  /// নতুন সংস্করণ থাকলে তার তথ্য, নইলে null। ইন্টারনেট না থাকলে চুপচাপ null।
  Future<UpdateInfo?> newerThan(int currentBuild);
}

class GithubUpdateChecker implements UpdateChecker {
  @override
  Future<UpdateInfo?> newerThan(int currentBuild) async {
    if (currentBuild <= 0) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse(_releaseApi));
      req.headers.set('Accept', 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final text = await res.transform(utf8.decoder).join();
      final info = parseUpdate(jsonDecode(text) as Map<String, dynamic>);
      if (info == null || info.build <= currentBuild) return null;
      return info;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
