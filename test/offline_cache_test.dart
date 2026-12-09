import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/data/business_cache.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/business/domain/business_repository.dart';

class _Repo implements BusinessRepository {
  _Repo(this.online);
  bool online;
  @override
  Future<Business?> fetchMine() async {
    if (!online) throw Exception('offline');
    return const Business(
        id: 'b1', ownerName: 'রহিম', name: 'রহিম স্টোর', type: BusinessType.grocery);
  }

  @override
  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  }) =>
      throw UnimplementedError();
}

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('khz');
    LocalCache.init(dir);
  });
  tearDown(() {
    LocalCache.reset();
    dir.deleteSync(recursive: true);
  });

  test('ক্যাশ লিখে পড়া যায়, অন্য ব্যবহারকারীর জন্য নয়', () {
    const b = Business(
        id: 'b1', ownerName: 'রহিম', name: 'রহিম স্টোর', type: BusinessType.pharmacy);
    BusinessCache.save('u1', b);
    expect(BusinessCache.load('u1')?.name, 'রহিম স্টোর');
    expect(BusinessCache.load('u1')?.type, BusinessType.pharmacy);
    expect(BusinessCache.load('u2'), isNull);
    BusinessCache.clear();
    expect(BusinessCache.load('u1'), isNull);
  });

  test('ইন্টারনেট না থাকলেও আগে দেখা ব্যবসা দিয়ে অ্যাপ খোলে', () async {
    final repo = _Repo(true);
    final c = ProviderContainer(overrides: [
      businessRepositoryProvider.overrideWithValue(repo),
      currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
    ]);
    addTearDown(c.dispose);
    await c.read(currentUserIdProvider.future);
    expect((await c.read(myBusinessProvider.future))?.name, 'রহিম স্টোর');

    repo.online = false;
    c.invalidate(myBusinessProvider);
    expect((await c.read(myBusinessProvider.future))?.name, 'রহিম স্টোর');
  });

  test('আগে কখনো না দেখা থাকলে অফলাইনে ত্রুটি আসে', () async {
    final c = ProviderContainer(overrides: [
      businessRepositoryProvider.overrideWithValue(_Repo(false)),
      currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
    ]);
    addTearDown(c.dispose);
    await c.read(currentUserIdProvider.future);
    await expectLater(c.read(myBusinessProvider.future), throwsException);
  });
}
