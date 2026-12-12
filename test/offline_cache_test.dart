import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/auth/application/auth_providers.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/data/business_cache.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/business/domain/business_repository.dart';

class _HangRepo implements BusinessRepository {
  @override
  Future<List<Business>> fetchAll() => Completer<List<Business>>().future; // কখনো শেষ হয় না
  @override
  Future<Business> update(String id, {required String name, String? address}) =>
      throw UnimplementedError();
  @override
  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  }) =>
      throw UnimplementedError();
}

class _Repo implements BusinessRepository {
  _Repo(this.online);
  bool online;
  @override
  Future<List<Business>> fetchAll() async {
    if (!online) throw Exception('offline');
    return const [
      Business(
          id: 'b1', ownerName: 'রহিম', name: 'রহিম স্টোর', type: BusinessType.grocery),
      Business(
          id: 'b2', ownerName: 'রহিম', name: 'রহিম ফার্মেসি', type: BusinessType.pharmacy),
    ];
  }

  @override
  Future<Business> update(String id, {required String name, String? address}) =>
      throw UnimplementedError();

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
    BusinessCache.saveAll('u1', [b]);
    expect(BusinessCache.loadAll('u1').single.name, 'রহিম স্টোর');
    expect(BusinessCache.loadAll('u1').single.type, BusinessType.pharmacy);
    expect(BusinessCache.loadAll('u2'), isEmpty);
    BusinessCache.saveSelected('u1', 'b1');
    expect(BusinessCache.loadSelected('u1'), 'b1');
    expect(BusinessCache.loadSelected('u2'), isNull);
    BusinessCache.clear();
    expect(BusinessCache.loadAll('u1'), isEmpty);
    expect(BusinessCache.loadSelected('u1'), isNull);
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
    c.invalidate(myBusinessesProvider);
    expect((await c.read(myBusinessProvider.future))?.name, 'রহিম স্টোর');
    expect((await c.read(myBusinessesProvider.future)).length, 2);
  });

  test('নেট আটকে (ঝুলে) থাকলেও ৩ সেকেন্ড পর ফোনে রাখা ব্যবসা দিয়ে অ্যাপ খোলে', () async {
    BusinessCache.saveAll('u1', const [
      Business(id: 'b1', ownerName: 'রহিম', name: 'রহিম স্টোর', type: BusinessType.grocery),
    ]);
    final c = ProviderContainer(overrides: [
      businessRepositoryProvider.overrideWithValue(_HangRepo()),
      currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
    ]);
    addTearDown(c.dispose);
    await c.read(currentUserIdProvider.future);
    final sw = Stopwatch()..start();
    expect((await c.read(myBusinessProvider.future))?.name, 'রহিম স্টোর');
    expect(sw.elapsed, lessThan(const Duration(seconds: 8)));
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

  test('বাছা ব্যবসা মনে থাকে, অফলাইনেও সেটাই খোলে', () async {
    final repo = _Repo(true);
    final c = ProviderContainer(overrides: [
      businessRepositoryProvider.overrideWithValue(repo),
      currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
    ]);
    addTearDown(c.dispose);
    await c.read(currentUserIdProvider.future);
    expect((await c.read(myBusinessProvider.future))?.id, 'b1'); // প্রাইমারি

    BusinessCache.saveSelected('u1', 'b2');
    c.invalidate(selectedBusinessIdProvider);
    expect((await c.read(myBusinessProvider.future))?.name, 'রহিম ফার্মেসি');

    repo.online = false;
    c.invalidate(myBusinessesProvider);
    expect((await c.read(myBusinessProvider.future))?.id, 'b2');
  });

  test('বাছা ব্যবসা আর না থাকলে প্রথমটি খোলে', () async {
    BusinessCache.saveSelected('u1', 'gone');
    final c = ProviderContainer(overrides: [
      businessRepositoryProvider.overrideWithValue(_Repo(true)),
      currentUserIdProvider.overrideWith((ref) => Stream.value('u1')),
    ]);
    addTearDown(c.dispose);
    await c.read(currentUserIdProvider.future);
    expect((await c.read(myBusinessProvider.future))?.id, 'b1');
  });
}
