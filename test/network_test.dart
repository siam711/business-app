import 'dart:async';
import 'dart:io';

import 'package:business_app/core/network/network_error.dart';
import 'package:business_app/core/network/timeout_client.dart';
import 'package:business_app/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('নেটের ত্রুটি চেনা যায়', () {
    expect(isNetworkError(const SocketException('x')), isTrue);
    expect(isNetworkError(TimeoutException('x')), isTrue);
    expect(isNetworkError(http.ClientException('x')), isTrue);
    expect(isNetworkError(AuthRetryableFetchException(message: 'x')), isTrue);
    expect(isNetworkError(Exception('অন্য')), isFalse);
    expect(isNetworkError(const AuthException('Invalid login credentials')), isFalse);
  });

  test('নেট না থাকলে লগইনে বাংলায় বলে, প্রথমবার নেট লাগে', () {
    final e = translateAuthError(const SocketException('x'));
    expect(e.message, contains('ইন্টারনেট নেই'));
    expect(e.message, contains('প্রথমবার'));
    expect(translateAuthError(TimeoutException('x')).message, contains('ইন্টারনেট নেই'));
  });

  test('ঝুলে থাকা অনুরোধ নির্দিষ্ট সময় পর ব্যর্থ হয়', () async {
    final hang = MockClient((_) => Completer<http.Response>().future);
    final c = TimeoutClient(hang, const Duration(milliseconds: 80));
    await expectLater(
        c.get(Uri.parse('https://x.test/rest/v1/businesses')), throwsA(isA<TimeoutException>()));
  });

  test('স্টোরেজের অনুরোধে বেশি সময় দেয়', () async {
    final slow = MockClient((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      return http.Response('ok', 200);
    });
    final c = TimeoutClient(
        slow, const Duration(milliseconds: 50), const Duration(seconds: 2));
    expect((await c.get(Uri.parse('https://x.test/storage/v1/object/b/f'))).statusCode, 200);
    await expectLater(c.get(Uri.parse('https://x.test/rest/v1/x')),
        throwsA(isA<TimeoutException>()));
  });

  test('দ্রুত সাড়া দিলে স্বাভাবিক', () async {
    final c = TimeoutClient(MockClient((_) async => http.Response('hi', 200)));
    expect((await c.get(Uri.parse('https://x.test/a'))).body, 'hi');
  });
}
