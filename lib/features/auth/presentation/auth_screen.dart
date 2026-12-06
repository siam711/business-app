import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../application/auth_providers.dart';
import '../domain/auth_repository.dart';
import 'validators.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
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
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!signedIn && mounted) {
          setState(() => _info =
              'অ্যাকাউন্ট খোলা হয়েছে। ইমেইলে পাঠানো লিংকে নিশ্চিত করে লগইন করুন।');
        }
      } else {
        await repo.signIn(email: _email.text.trim(), password: _password.text);
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবসার খাতা')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _isSignUp ? 'নতুন অ্যাকাউন্ট খুলুন' : 'লগইন করুন',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'ইমেইল',
                    filled: true,
                    fillColor: AppColors.card,
                  ),
                  validator: validateEmail,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  decoration: const InputDecoration(
                    labelText: 'পাসওয়ার্ড',
                    filled: true,
                    fillColor: AppColors.card,
                  ),
                  validator: validatePassword,
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.warning)),
          ],
          if (_info != null) ...[
            const SizedBox(height: 12),
            Text(_info!, style: const TextStyle(color: AppColors.success)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy
                  ? 'অপেক্ষা করুন…'
                  : (_isSignUp ? 'অ্যাকাউন্ট খুলুন' : 'লগইন')),
            ),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _isSignUp = !_isSignUp;
                      _error = null;
                      _info = null;
                    }),
            child: Text(_isSignUp
                ? 'আগেই অ্যাকাউন্ট আছে? লগইন করুন'
                : 'নতুন? অ্যাকাউন্ট খুলুন'),
          ),
        ],
      ),
    );
  }
}
