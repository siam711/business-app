import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_cache.dart';
import '../domain/backup.dart';
import 'backup_providers.dart';
import 'backup_service.dart';

/// অটো ব্যাকআপের সেটিং ও শেষ সময়, ফোনেই রাখা হয়।
class AutoBackupPrefs {
  static const _name = 'autobackup';

  static Map<String, dynamic> _read() {
    try {
      final raw = LocalCache.read(_name);
      if (raw == null) return {};
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static void _write(Map<String, dynamic> m) =>
      LocalCache.write(_name, jsonEncode(m));

  /// ডিফল্টে চালু।
  static bool get enabled => _read()['enabled'] != false;
  static set enabled(bool v) => _write({..._read(), 'enabled': v});

  static DateTime? get lastOk => _time('ok');
  static DateTime? get lastTry => _time('try');
  static set lastOk(DateTime? v) => _write({..._read(), 'ok': v?.toIso8601String()});
  static set lastTry(DateTime? v) => _write({..._read(), 'try': v?.toIso8601String()});

  static DateTime? _time(String k) {
    final s = _read()[k];
    return s is String ? DateTime.tryParse(s) : null;
  }
}

enum AutoBackupOutcome { done, off, notDue, empty, staleDevice, failed }

/// ৪ ঘন্টা পর পর চুপচাপ ক্লাউডে ব্যাকআপ নেয়। ভুল হলে ব্যবহারকারীকে বিরক্ত করে না।
class AutoBackupService {
  AutoBackupService(this._backup, this._cloud, this._local, {DateTime Function()? now})
      : _now = now ?? DateTime.now;
  final BackupService _backup;
  final CloudBackupRepository _cloud;
  final LocalDataSnapshot _local;
  final DateTime Function() _now;

  static const every = Duration(hours: 4);
  static const retryAfter = Duration(hours: 1);

  Future<AutoBackupOutcome> runIfDue() async {
    if (!AutoBackupPrefs.enabled) return AutoBackupOutcome.off;
    final now = _now();
    final ok = AutoBackupPrefs.lastOk;
    final tried = AutoBackupPrefs.lastTry;
    if (ok != null && now.difference(ok) < every) return AutoBackupOutcome.notDue;
    if (tried != null && now.difference(tried) < retryAfter) return AutoBackupOutcome.notDue;
    AutoBackupPrefs.lastTry = now;
    try {
      final rows = await _local.countRows();
      if (rows == 0) return AutoBackupOutcome.empty;
      // নতুন বা পুরোনো ফোনে কম হিসাব নিয়ে ক্লাউডের ভালো ব্যাকআপ যেন ঢেকে না যায়
      final info = await _cloud.fetchInfo();
      if (info != null && rows < info.rowCount) return AutoBackupOutcome.staleDevice;
      await _backup.backupNow();
      AutoBackupPrefs.lastOk = _now();
      return AutoBackupOutcome.done;
    } catch (_) {
      return AutoBackupOutcome.failed;
    }
  }
}

final autoBackupServiceProvider = Provider<AutoBackupService>((ref) => AutoBackupService(
      ref.watch(backupServiceProvider),
      ref.watch(cloudBackupRepositoryProvider),
      ref.watch(localSnapshotProvider),
    ));

final autoBackupEnabledProvider = StateProvider<bool>((ref) => AutoBackupPrefs.enabled);

/// শূন্য হলে অটো ব্যাকআপ চলবে না (টেস্টে ব্যবহার)।
final autoBackupDelayProvider =
    Provider<Duration>((ref) => const Duration(seconds: 10));

/// অ্যাপ খোলার একটু পরে এবং ব্যাকগ্রাউন্ড থেকে ফিরলে (সময় হয়ে থাকলে) ব্যাকআপ নেয়।
class AutoBackupRunner extends ConsumerStatefulWidget {
  const AutoBackupRunner({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AutoBackupRunner> createState() => _AutoBackupRunnerState();
}

class _AutoBackupRunnerState extends ConsumerState<AutoBackupRunner>
    with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _periodic;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final d = ref.read(autoBackupDelayProvider);
    if (d > Duration.zero) {
      _timer = Timer(d, _run);
      // অ্যাপ খোলা থাকলেও প্রতি আধা ঘণ্টায় দেখে, ৪ ঘণ্টা পার হলে ব্যাকআপ নেয়।
      _periodic = Timer.periodic(const Duration(minutes: 30), (_) => _run());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _periodic?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(autoBackupDelayProvider) > Duration.zero) {
      _run();
    }
  }

  Future<void> _run() async {
    if (!mounted) return;
    final o = await ref.read(autoBackupServiceProvider).runIfDue();
    if (o == AutoBackupOutcome.done && mounted) {
      ref.invalidate(cloudBackupInfoProvider);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
