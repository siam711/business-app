import 'business.dart';

abstract interface class BusinessRepository {
  /// বর্তমান ব্যবহারকারীর ব্যবসা; না থাকলে null।
  Future<Business?> fetchMine();

  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  });
}
