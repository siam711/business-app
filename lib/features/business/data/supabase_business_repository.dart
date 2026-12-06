import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/auth_repository.dart';
import '../domain/business.dart';
import '../domain/business_repository.dart';

class SupabaseBusinessRepository implements BusinessRepository {
  SupabaseBusinessRepository(this._client);
  final SupabaseClient _client;

  Business _fromRow(Map<String, dynamic> r) => Business(
        id: r['id'] as String,
        ownerName: r['owner_name'] as String,
        name: r['name'] as String,
        address: r['address'] as String?,
        type: BusinessType.fromCode(r['business_type'] as String),
      );

  @override
  Future<Business?> fetchMine() async {
    try {
      final row = await _client.from('businesses').select().maybeSingle();
      return row == null ? null : _fromRow(row);
    } on SocketException {
      throw const AppException('ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।');
    } on PostgrestException {
      throw const AppException('ব্যবসার তথ্য আনা যায়নি। আবার চেষ্টা করুন।');
    }
  }

  @override
  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  }) async {
    try {
      final row = await _client
          .from('businesses')
          .insert({
            'owner_name': ownerName,
            'name': name,
            'business_type': type.code,
            'address': address,
          })
          .select()
          .single();
      return _fromRow(row);
    } on SocketException {
      throw const AppException('ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।');
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AppException('এই অ্যাকাউন্টে ব্যবসা আগেই খোলা আছে।');
      }
      throw const AppException('ব্যবসা সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।');
    }
  }
}
