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
  Future<List<Business>> fetchAll() async {
    try {
      final rows = await _client.from('businesses').select().order('created_at');
      return [for (final r in rows) _fromRow(r)];
    } on SocketException {
      throw const AppException('ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।');
    } on PostgrestException {
      throw const AppException('ব্যবসার তথ্য আনা যায়নি। আবার চেষ্টা করুন।');
    }
  }

  @override
  Future<Business> update(String id,
      {required String name, String? address}) async {
    try {
      final row = await _client
          .from('businesses')
          .update({
            'name': name,
            'address': address,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id)
          .select()
          .single();
      return _fromRow(row);
    } on SocketException {
      throw const AppException('ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।');
    } on PostgrestException {
      throw const AppException('তথ্য বদলানো যায়নি। আবার চেষ্টা করুন।');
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
      if (e.code == '54000') {
        throw const AppException('সর্বোচ্চ ৫টি ব্যবসা খোলা যায়।');
      }
      throw const AppException('ব্যবসা সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।');
    }
  }
}
