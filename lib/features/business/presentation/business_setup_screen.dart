import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/domain/auth_repository.dart';
import '../../profile/application/profile_providers.dart';
import '../application/business_providers.dart';
import '../domain/business.dart';

class BusinessSetupScreen extends ConsumerStatefulWidget {
  const BusinessSetupScreen({super.key, this.additional = false});

  /// true হলে আগের ব্যবসার পাশে নতুন ব্যবসা যোগ হচ্ছে: লগআউট নেই, শেষে ব্যবসাটি ফেরত দিয়ে পাতা বন্ধ।
  final bool additional;

  @override
  ConsumerState<BusinessSetupScreen> createState() =>
      _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends ConsumerState<BusinessSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _ownerName = TextEditingController();
  final _name = TextEditingController();
  final _address = TextEditingController();
  BusinessType? _type;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // সাইনআপের নাম আগে থেকে বসে যায়; ইচ্ছে হলে বদলানো যায়
    ref.listenManual(myProfileProvider, (_, next) {
      final name = next.valueOrNull?.fullName;
      if (name != null && _ownerName.text.isEmpty) _ownerName.text = name;
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _ownerName.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_type == null) {
      setState(() => _error = 'ব্যবসার ধরন বাছুন');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নিশ্চিত করুন'),
        content: Text('ব্যবসা: ${_name.text.trim()}\n'
            'ধরন: ${_type!.label}\n'
            'মালিক: ${_ownerName.text.trim()}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('সংরক্ষণ করুন'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final address = _address.text.trim();
      final created = await ref.read(businessRepositoryProvider).create(
            ownerName: _ownerName.text.trim(),
            name: _name.text.trim(),
            type: _type!,
            address: address.isEmpty ? null : address,
          );
      ref.invalidate(myBusinessesProvider);
      if (widget.additional && mounted) Navigator.of(context).pop(created);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? v, String message) =>
      (v ?? '').trim().isEmpty ? message : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.additional ? 'নতুন ব্যবসা' : 'ব্যবসা সেটআপ'),
        actions: [
          if (!widget.additional)
          TextButton(
            onPressed:
                _busy ? null : () => ref.read(authRepositoryProvider).signOut(),
            child: const Text('লগআউট', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppFormCard(
            child: Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _ownerName,
                  decoration: appInput(
                      label: 'আপনার নাম', icon: Icons.person_outline),
                  validator: (v) => _required(v, 'আপনার নাম লিখুন'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: appInput(
                      label: 'ব্যবসার নাম', icon: Icons.storefront_outlined),
                  validator: (v) => _required(v, 'ব্যবসার নাম লিখুন'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  decoration: appInput(
                      label: 'ঠিকানা (ঐচ্ছিক)',
                      icon: Icons.location_on_outlined),
                ),
              ],
            ),
          )),
          const SizedBox(height: 20),
          const Text(
            'ব্যবসার ধরন',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in BusinessType.values)
                ChoiceChip(
                  label: Text(t.label),
                  selected: _type == t,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.card,
                  labelStyle: TextStyle(
                    color: _type == t ? Colors.white : AppColors.text,
                  ),
                  showCheckmark: false,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() {
                            _type = t;
                            _error = null;
                          }),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.warning)),
          ],
        ],
      ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ListenableBuilder(
                listenable: Listenable.merge([_ownerName, _name]),
                builder: (context, _) => appPrimaryButton(
                  label: _busy ? 'অপেক্ষা করুন…' : 'এগিয়ে যান',
                  onPressed: _busy ||
                          _type == null ||
                          _ownerName.text.trim().isEmpty ||
                          _name.text.trim().isEmpty
                      ? null
                      : _save,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
