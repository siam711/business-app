import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/auth_providers.dart';
import '../domain/auth_repository.dart';
import 'validators.dart';

/// নতুন অ্যাকাউন্টের ইমেইলে পাঠানো কোড বসিয়ে ইমেইল যাচাই করার পাতা।
/// সফল হলে স্বয়ংক্রিয়ভাবে লগইন হয়ে যায়।
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, required this.email, this.codeResent = false});
  final String email;

  /// সত্য হলে আগেই নতুন কোড পাঠানো হয়েছে (লগইনের সময় যাচাই বাকি থাকলে)।
  final bool codeResent;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _info = widget.codeResent
        ? 'নতুন কোড পাঠানো হয়েছে। ইনবক্স বা স্প্যাম ফোল্ডার দেখুন।'
        : 'আপনার ইমেইলে একটি কোড পাঠানো হয়েছে। ইনবক্স বা স্প্যাম ফোল্ডার দেখুন।';
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .verifySignUpCode(email: widget.email, code: normalizeCode(_code.text));
      // লগইন হয়ে গেছে; অ্যাপ নিজেই পরের পাতায় নিয়ে যাবে।
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await ref.read(authRepositoryProvider).resendSignUpCode(widget.email);
      if (mounted) setState(() => _info = 'নতুন কোড পাঠানো হয়েছে। আগের কোডটি আর চলবে না।');
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ইমেইল যাচাই')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.mark_email_read_outlined, size: 56, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(widget.email,
                key: const Key('verifyEmailAddr'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('এই ঠিকানায় যাওয়া কোডটি নিচে বসান।',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText)),
            const SizedBox(height: 18),
            Form(
              key: _form,
              child: TextFormField(
                key: const Key('verifyCode'),
                controller: _code,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯ ]')),
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: appInput(label: 'ইমেইলে পাওয়া কোড', icon: Icons.pin_outlined),
                validator: validateResetCode,
              ),
            ),
            const SizedBox(height: 14),
            appPrimaryButton(
              label: _busy ? 'অপেক্ষা করুন…' : 'যাচাই করুন',
              onPressed: _busy ? null : _verify,
            ),
            TextButton(
              key: const Key('resendCode'),
              onPressed: _busy ? null : _resend,
              child: const Text('আবার কোড পাঠান',
                  style: TextStyle(color: AppColors.darkOrange)),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: AppColors.warning)),
              ),
            if (_info != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_info!, style: const TextStyle(color: AppColors.success)),
              ),
          ],
        ),
      );
}
