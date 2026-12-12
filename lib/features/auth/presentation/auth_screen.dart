import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/auth_providers.dart';
import '../domain/auth_repository.dart';
import 'forgot_password_screen.dart';
import 'verify_email_screen.dart';
import 'validators.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      if (_isSignUp) {
        final signedIn = await repo.signUp(
          fullName: _name.text.trim(),
          phone: normalizePhone(_phone.text),
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!signedIn && mounted) {
          await Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => VerifyEmailScreen(email: _email.text.trim())));
        }
      } else {
        await repo.signIn(email: _email.text.trim(), password: _password.text);
      }
    } on EmailNotConfirmedException {
      // আগে অ্যাকাউন্ট খুলেছিলেন কিন্তু কোড বসাননি: নতুন কোড পাঠিয়ে যাচাইয়ের পাতায় নিই।
      try {
        await repo.resendSignUpCode(_email.text.trim());
      } on AppException catch (_) {}
      if (mounted) {
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => VerifyEmailScreen(email: _email.text.trim(), codeResent: true)));
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggleMode() => setState(() {
        _isSignUp = !_isSignUp;
        _error = null;
        _info = null;
      });

  bool get _ready =>
      _email.text.trim().isNotEmpty &&
      _password.text.isNotEmpty &&
      (!_isSignUp ||
          (_name.text.trim().isNotEmpty && _phone.text.trim().isNotEmpty));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
                children: [
                  Row(
                    children: [
                      Image.asset('assets/images/logo.png',
                          width: 52, height: 52),
                      const SizedBox(width: 12),
                      const Text(
                        'Khatazo',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkOrange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Text(
                    _isSignUp
                        ? 'নতুন অ্যাকাউন্ট খুলুন'
                        : 'আপনার অ্যাকাউন্টে লগইন করুন',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 20),
                  Form(
                    key: _form,
                    child: Column(
                      children: [
                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.name],
                            decoration: appInput(
                                label: 'আপনার নাম',
                                icon: Icons.person_outline),
                            validator: validateName,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            autofillHints: const [
                              AutofillHints.telephoneNumber
                            ],
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9০-৯+\- ]')),
                              LengthLimitingTextInputFormatter(16),
                            ],
                            decoration: appInput(
                              label: 'মোবাইল নম্বর',
                              icon: Icons.phone_outlined,
                              hint: '০১৭১২৩৪৫৬৭৮',
                            ),
                            validator: validatePhone,
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: appInput(
                              label: 'ইমেইল', icon: Icons.mail_outline),
                          validator: validateEmail,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: _hidePassword,
                          autofillHints: const [AutofillHints.password],
                          decoration: appInput(
                            label: 'পাসওয়ার্ড',
                            icon: Icons.lock_outline,
                            suffix: IconButton(
                              tooltip: _hidePassword ? 'দেখান' : 'লুকান',
                              icon: Icon(_hidePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword),
                            ),
                          ),
                          validator: validatePassword,
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!,
                        style: const TextStyle(color: AppColors.warning)),
                  ],
                  if (_info != null) ...[
                    const SizedBox(height: 12),
                    Text(_info!,
                        style: const TextStyle(color: AppColors.success)),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                children: [
                  ListenableBuilder(
                    listenable:
                        Listenable.merge([_name, _phone, _email, _password]),
                    builder: (context, _) => appPrimaryButton(
                      label: _busy
                          ? 'অপেক্ষা করুন…'
                          : (_isSignUp ? 'অ্যাকাউন্ট খুলুন' : 'লগইন'),
                      onPressed: _busy || !_ready ? null : _submit,
                    ),
                  ),
                  if (!_isSignUp)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => ForgotPasswordScreen(
                                  initialEmail: _email.text.trim()))),
                      child: const Text('পাসওয়ার্ড ভুলে গেছেন?',
                          style: TextStyle(color: AppColors.darkOrange)),
                    ),
                  TextButton(
                    onPressed: _busy ? null : _toggleMode,
                    child: Text(
                      _isSignUp
                          ? 'আগেই অ্যাকাউন্ট আছে? লগইন করুন'
                          : 'নতুন? অ্যাকাউন্ট খুলুন',
                      style: const TextStyle(color: AppColors.darkOrange),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
