import 'dart:convert';
import 'dart:io';

/// অ্যাপ বিল্ডের নম্বর। CI বিল্ডে --dart-define দিয়ে বসে; ডেভেলপমেন্টে ০ (যাচাই বন্ধ)।
const int kBuildNumber = int.fromEnvironment('BUILD_NUMBER', defaultValue: 0);

const _apkUrl =
    'https://github.com/siam711/business-app/releases/download/test-latest/khatazo.apk';
const _versionUrl =
    'https://github.com/siam711/business-app/releases/download/test-latest/version.txt';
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

/// version.txt-এর লেখা (শুধু সংখ্যা) থেকে নতুন সংস্করণ। না পেলে null।
UpdateInfo? parseVersionText(String text) {
  final n = int.tryParse(text.trim());
  if (n == null || n <= 0) return null;
  return UpdateInfo(build: n, url: _apkUrl);
}

abstract interface class UpdateChecker {
  /// নতুন সংস্করণ থাকলে তার তথ্য, নইলে null। ইন্টারনেট না থাকলে চুপচাপ null।
  Future<UpdateInfo?> newerThan(int currentBuild);
}

class GithubUpdateChecker implements UpdateChecker {
  Future<String?> _get(String url, {Map<String, String> headers = const {}}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse(url));
      headers.forEach(req.headers.set);
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<UpdateInfo?> newerThan(int currentBuild) async {
    if (currentBuild <= 0) return null;
    // প্রথমে ছোট version.txt (GitHub API-র সীমা লাগে না), না পেলে API
    var info = parseVersionText(await _get(_versionUrl) ?? '');
    if (info == null) {
      final body = await _get(_releaseApi,
          headers: {'Accept': 'application/vnd.github+json'});
      if (body != null) {
        try {
          info = parseUpdate(jsonDecode(body) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    if (info == null || info.build <= currentBuild) return null;
    return info;
  }
}
