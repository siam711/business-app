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
    if (signUpNeedsCode) return false;
    _userId = 'u1';
    _ctrl.add(_userId);
    return true;
  }

  bool signUpNeedsCode = false;
  bool unconfirmedOnSignIn = false;
  String correctPassword = 'correct1';
  final resent = <String>[];
  String? lastVerified;

  @override
  Future<void> verifySignUpCode({required String email, required String code}) async {
    if (code != validCode) throw const AppException('কোডটি ভুল, মেয়াদ শেষ, বা আগেই ব্যবহার হয়েছে।');
    lastVerified = email;
    _userId = 'u1';
    _ctrl.add(_userId);
  }

  @override
  Future<void> resendSignUpCode(String email) async => resent.add(email);

  @override
  Future<void> verifyPassword(String password) async {
    if (password != correctPassword) throw const AppException('ইমেইল বা পাসওয়ার্ড ভুল।');
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (unconfirmedOnSignIn) throw const EmailNotConfirmedException();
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
  FakeBusinessRepository([Business? stored]) {
    if (stored != null) all.add(stored);
  }
  final List<Business> all = [];
  int createCalls = 0;

  Business? get stored => all.isEmpty ? null : all.first;

  @override
  Future<List<Business>> fetchAll() async => List.of(all);

  @override
  Future<Business> create({
    required String ownerName,
    required String name,
    required BusinessType type,
    String? address,
  }) async {
    createCalls++;
    if (all.length >= maxBusinesses) {
      throw const AppException('সর্বোচ্চ ৫টি ব্যবসা খোলা যায়।');
    }
    final b = Business(
      id: 'b${all.length + 1}',
      ownerName: ownerName,
      name: name,
      type: type,
      address: address,
    );
    all.add(b);
    return b;
  }

  @override
  Future<Business> update(String id,
      {required String name, String? address}) async {
    final i = all.indexWhere((b) => b.id == id);
    final o = all[i];
    return all[i] = Business(
        id: o.id, ownerName: o.ownerName, name: name, type: o.type, address: address);
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.stored]);
  Profile? stored;

  @override
  Future<Profile?> fetchMine() async => stored;
}
