import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_error.dart';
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

  /// শেষ সফল ব্যাকআপের সময় ফোনে মোট কত সারি ছিল (এরপর নতুন এন্ট্রি হলে বোঝা যায়)।
  static int? get rowsAtOk => _read()['rowsAtOk'] as int?;
  static set rowsAtOk(int? v) => _write({..._read(), 'rowsAtOk': v});

  /// নেট না থাকায় ব্যাকআপ আটকে আছে; নেট এলেই আগে ব্যাকআপ নেওয়া হবে।
  static bool get offlineSeen => _read()['offline'] == true;
  static set offlineSeen(bool v) => _write({..._read(), 'offline': v});

  /// অ্যাপে অটো ব্যাকআপ প্রথম দেখা গেছে কবে (কখনো ব্যাকআপ না হলে এখান থেকে গোনা হয়)।
  static DateTime? get firstSeen => _time('first');
  static set firstSeen(DateTime? v) => _write({..._read(), 'first': v?.toIso8601String()});

  /// কত দিন ধরে ব্যাকআপ হয়নি; ৭ দিনের কম হলে (বা তথ্য না থাকলে) null।
  static int? staleDays(DateTime now) {
    final from = lastOk ?? firstSeen;
    if (from == null) return null;
    final d = now.difference(from).inDays;
    return d >= 7 ? d : null;
  }

  static DateTime? get lastProbe => _time('probe');
  static set lastProbe(DateTime? v) => _write({..._read(), 'probe': v?.toIso8601String()});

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

  /// নতুন এন্ট্রি হলে নেট এসেছে কি না দেখার ব্যবধান।
  static const probeEvery = Duration(minutes: 2);

  Future<AutoBackupOutcome> runIfDue() async {
    final now = _now();
    if (AutoBackupPrefs.firstSeen == null) AutoBackupPrefs.firstSeen = now;
    if (!AutoBackupPrefs.enabled) return AutoBackupOutcome.off;
    final ok = AutoBackupPrefs.lastOk;
    final tried = AutoBackupPrefs.lastTry;
    final probed = AutoBackupPrefs.lastProbe;
    final due = ok == null || now.difference(ok) >= every;
    final catchUp = AutoBackupPrefs.offlineSeen;

    if (!due && !catchUp) {
      // সময় হয়নি। তবে নেট ছাড়া নতুন এন্ট্রি জমেছে কি না দেখি।
      final base = AutoBackupPrefs.rowsAtOk;
      if (base == null) return AutoBackupOutcome.notDue;
      if (probed != null && now.difference(probed) < probeEvery) {
        return AutoBackupOutcome.notDue;
      }
      AutoBackupPrefs.lastProbe = now;
      try {
        if (await _local.countRows() == base) return AutoBackupOutcome.notDue;
        await _cloud.fetchInfo(); // নেট আছে কি না যাচাই
      } catch (e) {
        if (isNetworkError(e)) AutoBackupPrefs.offlineSeen = true;
      }
      return AutoBackupOutcome.notDue;
    }

    if (catchUp) {
      if (probed != null && now.difference(probed) < probeEvery) {
        return AutoBackupOutcome.notDue;
      }
      AutoBackupPrefs.lastProbe = now;
    } else if (tried != null && now.difference(tried) < retryAfter) {
      return AutoBackupOutcome.notDue;
    }

    AutoBackupPrefs.lastTry = now;
    try {
      final rows = await _local.countRows();
      if (rows == 0) {
        AutoBackupPrefs.offlineSeen = false;
        return AutoBackupOutcome.empty;
      }
      // নতুন বা পুরোনো ফোনে কম হিসাব নিয়ে ক্লাউডের ভালো ব্যাকআপ যেন ঢেকে না যায়
      final info = await _cloud.fetchInfo();
      if (info != null && rows < info.rowCount) {
        AutoBackupPrefs.offlineSeen = false;
        return AutoBackupOutcome.staleDevice;
      }
      await _backup.backupNow();
      AutoBackupPrefs.lastOk = _now();
      AutoBackupPrefs.rowsAtOk = rows;
      AutoBackupPrefs.offlineSeen = false;
      return AutoBackupOutcome.done;
    } catch (e) {
      // নেটের সমস্যা হলে মনে রাখি: নেট এলেই (২ মিনিটের মধ্যে) ব্যাকআপ নেওয়া হবে।
      if (isNetworkError(e)) AutoBackupPrefs.offlineSeen = true;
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
      // অ্যাপ খোলা থাকলে প্রতি ২ মিনিটে হালকা করে দেখে: ৪ ঘণ্টা পার হলে, বা নেট ছাড়া করা এন্ট্রি নেট আসার পর, ব্যাকআপ নেয়।
      _periodic = Timer.periodic(const Duration(minutes: 2), (_) => _run());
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
