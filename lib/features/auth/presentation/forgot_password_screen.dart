import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/auth_providers.dart';
import '../domain/auth_repository.dart';
import 'validators.dart';

/// ধাপ ১: ইমেইল দিয়ে কোড নিন। ধাপ ২: কোড ও নতুন পাসওয়ার্ড দিন।
/// সফল হলে স্বয়ংক্রিয়ভাবে লগইন হয়ে যায়।
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_emailForm.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendResetCode(_email.text.trim());
      if (mounted) {
        setState(() {
          _codeSent = true;
          _info =
              'কোড পাঠানো হয়েছে (ইমেইল ঠিক থাকলে)। ইনবক্স বা স্প্যাম ফোল্ডার দেখুন।';
        });
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (!_resetForm.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            email: _email.text.trim(),
            code: normalizeCode(_code.text),
            newPassword: _password.text,
          );
      // লগইন হয়ে গেছে; অ্যাপ নিজেই হোমে নিয়ে যাবে।
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('পাসওয়ার্ড ভুলে গেছি')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Form(
              key: _emailForm,
              child: TextFormField(
                controller: _email,
                enabled: !_codeSent,
                keyboardType: TextInputType.emailAddress,
                decoration:
                    appInput(label: 'ইমেইল', icon: Icons.mail_outline),
                validator: validateEmail,
              ),
            ),
            const SizedBox(height: 14),
            if (!_codeSent)
              appPrimaryButton(
                label: _busy ? 'অপেক্ষা করুন…' : 'কোড পাঠান',
                onPressed: _busy ? null : _sendCode,
              )
            else
              Form(
                key: _resetForm,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯ ]')),
                        LengthLimitingTextInputFormatter(12),
                      ],
                      decoration: appInput(
                          label: 'ইমেইলে পাওয়া কোড',
                          icon: Icons.pin_outlined),
                      validator: validateResetCode,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _hide,
                      decoration: appInput(
                        label: 'নতুন পাসওয়ার্ড',
                        icon: Icons.lock_outline,
                        suffix: IconButton(
                          tooltip: _hide ? 'দেখান' : 'লুকান',
                          icon: Icon(_hide
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: validatePassword,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirm,
                      obscureText: _hide,
                      decoration: appInput(
                          label: 'নতুন পাসওয়ার্ড আবার লিখুন',
                          icon: Icons.lock_outline),
                      validator: (v) => v != _password.text
                          ? 'দুটো পাসওয়ার্ড মিলছে না'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    appPrimaryButton(
                      label: _busy ? 'অপেক্ষা করুন…' : 'পাসওয়ার্ড বদলান',
                      onPressed: _busy ? null : _reset,
                    ),
                    TextButton(
                      onPressed: _busy ? null : _sendCode,
                      child: const Text('আবার কোড পাঠান',
                          style: TextStyle(color: AppColors.darkOrange)),
                    ),
                  ],
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.warning)),
              ),
            if (_info != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_info!,
                    style: const TextStyle(color: AppColors.success)),
              ),
          ],
        ),
      );
}
