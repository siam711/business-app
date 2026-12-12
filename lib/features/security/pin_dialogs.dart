import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/money/money_format.dart';
import '../../core/theme/app_colors.dart';
import '../auth/application/auth_providers.dart';
import '../auth/presentation/validators.dart';
import 'pin_store.dart';

final pinStoreProvider = Provider<PinStore>((ref) =>
    PinStore(ref.watch(authRepositoryProvider).currentUserId ?? 'anon'));

String _digits(String s) => normalizeCode(s);

List<TextInputFormatter> _pinFormat() => [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]')),
      LengthLimitingTextInputFormatter(4),
    ];

/// গুরুত্বপূর্ণ কাজের আগে ডাকুন। পিন না থাকলে সেট করতে বলে; থাকলে চায়।
/// ঠিক হলে true।
Future<bool> requirePin(BuildContext context, WidgetRef ref) async {
  final store = ref.read(pinStoreProvider);
  if (!store.hasPin) {
    return await showSetPinDialog(context, ref, firstTime: true) ?? false;
  }
  return await showEnterPinDialog(context, ref) ?? false;
}

Future<bool?> showSetPinDialog(BuildContext context, WidgetRef ref,
        {bool firstTime = false}) =>
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SetPinDialog(store: ref.read(pinStoreProvider), firstTime: firstTime),
    );

Future<bool?> showEnterPinDialog(BuildContext context, WidgetRef ref) => showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EnterPinDialog(store: ref.read(pinStoreProvider)),
    );

/// পিন বদলানো: আগের পিন চায়, তারপর নতুন পিন।
Future<bool> changePin(BuildContext context, WidgetRef ref) async {
  if (ref.read(pinStoreProvider).hasPin) {
    final ok = await showEnterPinDialog(context, ref);
    if (ok != true || !context.mounted) return false;
  }
  return await showSetPinDialog(context, ref) ?? false;
}

/// ভুলে গেলে: অ্যাকাউন্টের পাসওয়ার্ড দিয়ে পরিচয় দেখিয়ে নতুন পিন।
Future<bool> resetPin(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => const _PasswordDialog(),
  );
  if (ok != true || !context.mounted) return false;
  return await showSetPinDialog(context, ref) ?? false;
}

class _SetPinDialog extends StatefulWidget {
  const _SetPinDialog({required this.store, required this.firstTime});
  final PinStore store;
  final bool firstTime;

  @override
  State<_SetPinDialog> createState() => _SetPinDialogState();
}

class _SetPinDialogState extends State<_SetPinDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  void _save() {
    final a = _digits(_a.text);
    final b = _digits(_b.text);
    if (!PinStore.isValidPin(a)) {
      setState(() => _error = 'পিন ঠিক ৪টি সংখ্যার হতে হবে।');
      return;
    }
    if (a != b) {
      setState(() => _error = 'দুটো পিন মিলছে না।');
      return;
    }
    widget.store.setPin(a);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.firstTime ? 'নিরাপত্তা পিন সেট করুন' : 'নতুন পিন'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (widget.firstTime)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                  'কাস্টমার মুছতে এই ৪ সংখ্যার পিন লাগবে। পিন শুধু আপনি জানবেন, কাউকে বলবেন না।',
                  style: TextStyle(fontSize: 13, color: AppColors.secondaryText)),
            ),
          TextField(
            key: const Key('pinNew'),
            controller: _a,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: _pinFormat(),
            decoration: const InputDecoration(labelText: 'নতুন পিন (৪ সংখ্যা)'),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('pinConfirm'),
            controller: _b,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: _pinFormat(),
            decoration: const InputDecoration(labelText: 'আবার লিখুন'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  key: const Key('pinError'),
                  style: const TextStyle(color: AppColors.warning, fontSize: 13)),
            ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('বাদ')),
          FilledButton(
              key: const Key('pinSave'), onPressed: _save, child: const Text('সংরক্ষণ')),
        ],
      );
}

class _EnterPinDialog extends ConsumerStatefulWidget {
  const _EnterPinDialog({required this.store});
  final PinStore store;

  @override
  ConsumerState<_EnterPinDialog> createState() => _EnterPinDialogState();
}

class _EnterPinDialogState extends ConsumerState<_EnterPinDialog> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _lockText(Duration d) =>
      'অনেকবার ভুল হয়েছে। ${toBanglaDigits('${(d.inSeconds / 60).ceil()}')} মিনিট পর আবার চেষ্টা করুন, '
      'অথবা "পিন ভুলে গেছি" চাপুন।';

  void _ok() {
    final pin = _digits(_c.text);
    final lock = widget.store.lockRemaining;
    if (lock != null) {
      setState(() => _error = _lockText(lock));
      return;
    }
    switch (widget.store.check(pin)) {
      case PinResult.ok:
        Navigator.pop(context, true);
      case PinResult.wrong:
        _c.clear();
        setState(() => _error = 'পিন ভুল। আর ${toBanglaDigits('${widget.store.triesLeft}')} বার চেষ্টা করা যাবে।');
      case PinResult.locked:
        _c.clear();
        setState(() => _error = _lockText(widget.store.lockRemaining ?? PinStore.lockFor));
    }
  }

  Future<void> _forgot() async {
    final done = await resetPin(context, ref);
    if (done && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('পিন দিন'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            key: const Key('pinField'),
            controller: _c,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: _pinFormat(),
            decoration: const InputDecoration(labelText: '৪ সংখ্যার পিন'),
            onSubmitted: (_) => _ok(),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  key: const Key('pinError'),
                  style: const TextStyle(color: AppColors.warning, fontSize: 13)),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('pinForgot'),
              onPressed: _forgot,
              child: const Text('পিন ভুলে গেছি',
                  style: TextStyle(color: AppColors.darkOrange)),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('বাদ')),
          FilledButton(key: const Key('pinOk'), onPressed: _ok, child: const Text('নিশ্চিত')),
        ],
      );
}

class _PasswordDialog extends ConsumerStatefulWidget {
  const _PasswordDialog();
  @override
  ConsumerState<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends ConsumerState<_PasswordDialog> {
  final _c = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_c.text.isEmpty) {
      setState(() => _error = 'পাসওয়ার্ড লিখুন।');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).verifyPassword(_c.text);
      if (mounted) Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('পিন রিসেট'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('নিজেকে চেনাতে আপনার অ্যাকাউন্টের পাসওয়ার্ড দিন (ইন্টারনেট লাগবে)।',
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText)),
          const SizedBox(height: 8),
          TextField(
            key: const Key('pwField'),
            controller: _c,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'অ্যাকাউন্টের পাসওয়ার্ড'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  key: const Key('pwError'),
                  style: const TextStyle(color: AppColors.warning, fontSize: 13)),
            ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('বাদ')),
          FilledButton(
              key: const Key('pwOk'),
              onPressed: _busy ? null : _go,
              child: Text(_busy ? 'অপেক্ষা করুন…' : 'চালিয়ে যান')),
        ],
      );
}
