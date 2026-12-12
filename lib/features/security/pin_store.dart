import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../../core/storage/local_cache.dart';

enum PinResult { ok, wrong, locked }

/// ৪ সংখ্যার নিরাপত্তা পিন, ফোনেই থাকে। পিন নিজে রাখা হয় না, শুধু নুন (salt) মিশিয়ে হ্যাশ রাখা হয়।
/// ৫ বার ভুল দিলে ৫ মিনিটের জন্য আটকে যায়।
class PinStore {
  PinStore(this.userId, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final String userId;
  final DateTime Function() _now;

  static const maxFails = 5;
  static const lockFor = Duration(minutes: 5);

  String get _name => 'pin_$userId';

  Map<String, dynamic> _read() {
    try {
      final raw = LocalCache.read(_name);
      if (raw == null) return {};
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  void _write(Map<String, dynamic> m) => LocalCache.write(_name, jsonEncode(m));

  bool get hasPin => _read()['hash'] is String;

  static String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static bool isValidPin(String pin) => RegExp(r'^[0-9]{4}$').hasMatch(pin);

  /// নতুন পিন বসায় (আগেরটা বাতিল, ভুলের গণনা শূন্য)।
  void setPin(String pin) {
    if (!isValidPin(pin)) throw ArgumentError('পিন ৪ সংখ্যার হতে হবে');
    final r = Random.secure();
    final salt = base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
    _write({'salt': salt, 'hash': _hash(salt, pin), 'fails': 0});
  }

  /// আটকে থাকলে বাকি সময়, নইলে null।
  Duration? get lockRemaining {
    final u = _read()['lockUntil'];
    if (u is! String) return null;
    final t = DateTime.tryParse(u);
    if (t == null) return null;
    final left = t.difference(_now());
    return left > Duration.zero ? left : null;
  }

  int get triesLeft => maxFails - ((_read()['fails'] as int?) ?? 0);

  PinResult check(String pin) {
    final m = _read();
    if (m['hash'] is! String) return PinResult.wrong;
    if (lockRemaining != null) return PinResult.locked;
    if (_hash(m['salt'] as String, pin) == m['hash']) {
      _write({'salt': m['salt'], 'hash': m['hash'], 'fails': 0});
      return PinResult.ok;
    }
    final fails = ((m['fails'] as int?) ?? 0) + 1;
    if (fails >= maxFails) {
      _write({
        'salt': m['salt'],
        'hash': m['hash'],
        'fails': 0,
        'lockUntil': _now().add(lockFor).toIso8601String(),
      });
      return PinResult.locked;
    }
    _write({'salt': m['salt'], 'hash': m['hash'], 'fails': fails});
    return PinResult.wrong;
  }

  void clear() => LocalCache.delete(_name);
}
