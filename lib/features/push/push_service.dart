import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../announcements/application/announcement_providers.dart';

/// ফোনের নোটিফিকেশন (অ্যাপ বন্ধ থাকলেও) পাওয়ার জন্য ফোনকে সার্ভারে নিবন্ধন করে।
abstract interface class PushService {
  /// অনুমতি চায়, ফোনের টোকেন সার্ভারে রাখে। কিছু ভুল হলে চুপচাপ থামে; অ্যাপ চলে।
  Future<void> register();

  /// লগআউটের সময় এই ফোনকে ব্যবহারকারী থেকে আলাদা করে।
  Future<void> unregister();
}

class FirebasePushService implements PushService {
  FirebasePushService(this._client, this._onForeground);
  final SupabaseClient Function() _client;
  final void Function() _onForeground;

  String? _token;
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<RemoteMessage>? _fgSub;

  bool get _ready {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _send(String token) =>
      _client().rpc('register_device_token', params: {'p_token': token});

  @override
  Future<void> register() async {
    if (!_ready) return;
    try {
      final m = FirebaseMessaging.instance;
      await m.requestPermission();
      final t = await m.getToken();
      if (t != null) {
        _token = t;
        await _send(t);
      }
      _refreshSub ??= m.onTokenRefresh.listen((t) {
        _token = t;
        _send(t).catchError((_) {});
      });
      _fgSub ??= FirebaseMessaging.onMessage.listen((_) => _onForeground());
    } catch (_) {}
  }

  @override
  Future<void> unregister() async {
    if (!_ready) return;
    try {
      await _refreshSub?.cancel();
      await _fgSub?.cancel();
      _refreshSub = null;
      _fgSub = null;
      final t = _token;
      if (t != null) {
        await _client().rpc('unregister_device_token', params: {'p_token': t});
      }
      await FirebaseMessaging.instance.deleteToken();
      _token = null;
    } catch (_) {}
  }
}

final pushServiceProvider = Provider<PushService>((ref) => FirebasePushService(
      () => Supabase.instance.client,
      () => ref.invalidate(announcementsProvider),
    ));

/// ব্যবসা খোলা হলে একবার ফোনকে নিবন্ধন করে।
class PushRegistrar extends ConsumerStatefulWidget {
  const PushRegistrar({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PushRegistrar> createState() => _PushRegistrarState();
}

class _PushRegistrarState extends ConsumerState<PushRegistrar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => ref.read(pushServiceProvider).register());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
