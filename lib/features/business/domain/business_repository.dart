import 'business.dart';

abstract interface class BusinessRepository {
  /// বর্তমান ব্যবহারকারীর সব ব্যবসা, পুরোনোটি আগে (প্রথমটি "প্রাইমারি")।
  Future<List<Business>> fetchAll();

  /// সর্বোচ্চ [maxBusinesses]টি।
  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  });

  /// শুধু নাম ও ঠিকানা বদলায়; ধরন বদলানো যায় না।
  Future<Business> update(String id, {required String name, String? address});
}

const maxBusinesses = 5;
