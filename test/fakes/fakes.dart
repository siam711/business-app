import 'dart:async';

import 'package:business_app/features/auth/domain/auth_repository.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/business/domain/business_repository.dart';
import 'package:business_app/features/profile/domain/profile.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? userId}) : _userId = userId;
  String? _userId;
  final _ctrl = StreamController<String?>.broadcast();
  bool failNextSignIn = false;
  Map<String, String>? lastSignUp;

  @override
  String? get currentUserId => _userId;

  @override
  Stream<String?> userIdChanges() => _ctrl.stream;

  @override
  Future<bool> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    lastSignUp = {'name': fullName, 'phone': phone, 'email': email};
    _userId = 'u1';
    _ctrl.add(_userId);
    return true;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (failNextSignIn) throw const AppException('ইমেইল বা পাসওয়ার্ড ভুল।');
    _userId = 'u1';
    _ctrl.add(_userId);
  }

  @override
  Future<void> signOut() async {
    _userId = null;
    _ctrl.add(null);
  }

  final sentCodes = <String>[];
  Map<String, String>? lastReset;
  bool failResetCode = false;
  String validCode = '123456';

  @override
  Future<void> sendResetCode(String email) async {
    if (failResetCode) throw const AppException('ইন্টারনেট নেই।');
    sentCodes.add(email);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (code != validCode) {
      throw const AppException('কোডটি ভুল বা মেয়াদ শেষ। নতুন কোড নিন।');
    }
    lastReset = {'email': email, 'password': newPassword};
    _userId = 'u1';
    _ctrl.add(_userId);
  }
}

class FakeBusinessRepository implements BusinessRepository {
  FakeBusinessRepository([this.stored]);
  Business? stored;
  int createCalls = 0;

  @override
  Future<Business?> fetchMine() async => stored;

  @override
  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  }) async {
    createCalls++;
    return stored = Business(
      id: 'b1',
      ownerName: ownerName,
      name: name,
      type: type,
      address: address,
    );
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.stored]);
  Profile? stored;

  @override
  Future<Profile?> fetchMine() async => stored;
}
