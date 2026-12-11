import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../../auth/presentation/validators.dart';
import '../../subscription/application/gold_gate.dart';
import '../application/party_providers.dart';
import '../domain/party.dart';

final _decimalFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'));

/// নতুন কাস্টমার/সাপ্লায়ার (party == null) অথবা নাম-ফোন-ঠিকানা বদল।
class PartyFormScreen extends ConsumerStatefulWidget {
  const PartyFormScreen({super.key, required this.kind, this.party});
  final PartyKind kind;
  final Party? party;

  @override
  ConsumerState<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends ConsumerState<PartyFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.party?.name ?? '');
  late final _phone = TextEditingController(text: widget.party?.phone ?? '');
  late final _address =
      TextEditingController(text: widget.party?.address ?? '');
  final _opening = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.party != null;
  PartyKind get _kind => widget.kind;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _opening.dispose();
    super.dispose();
  }

  String? _phoneError(String? v) {
    if ((v ?? '').trim().isEmpty) return null; // ঐচ্ছিক
    return validatePhone(v);
  }

  String? _openingError(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    return parseTakaToPaisa(v!) == null ? 'সঠিক টাকার অঙ্ক লিখুন' : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final phone =
        _phone.text.trim().isEmpty ? null : normalizePhone(_phone.text);
    final opening =
        _opening.text.trim().isEmpty ? 0 : parseTakaToPaisa(_opening.text)!;

    // ফ্রি ভার্সনে ৩০ জনের বেশি কাস্টমার যোগ করা যায় না (গোল্ডে সীমা নেই)।
    if (!_isEdit && _kind == PartyKind.customer) {
      final count =
          (await ref.read(partyRepositoryProvider).watchAll(PartyKind.customer).first).length;
      if (count >= freeCustomerLimit) {
        if (!mounted) return;
        if (!await goldOpen(context, ref, GoldFeature.customers)) return;
        if (!mounted) return;
      }
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নিশ্চিত করুন'),
        content: Text('${_kind.label}: ${_name.text.trim()}'
            '${phone == null ? '' : '\nমোবাইল: ${toBanglaDigits(phone)}'}'
            '${_isEdit || opening == 0 ? '' : '\nশুরুর ${_kind.balanceLabel}: ${formatTaka(opening)}'}'),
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
      final repo = ref.read(partyRepositoryProvider);
      if (_isEdit) {
        await repo.update(widget.party!.id,
            name: _name.text, phone: phone, address: _address.text);
      } else {
        await repo.add(
          kind: _kind,
          name: _name.text,
          phone: phone,
          address: _address.text,
          openingBalancePaisa: opening,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? '${_kind.label}ের তথ্য বদলান' : 'নতুন ${_kind.label}'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Form(
                  key: _form,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: appInput(
                            label: '${_kind.label}ের নাম',
                            icon: Icons.person_outline),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'নাম লিখুন'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: appInput(
                            label: 'মোবাইল নম্বর (ঐচ্ছিক)',
                            icon: Icons.phone_outlined),
                        validator: _phoneError,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _address,
                        decoration: appInput(
                            label: 'ঠিকানা (ঐচ্ছিক)',
                            icon: Icons.location_on_outlined),
                      ),
                      if (!_isEdit) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _opening,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [_decimalFormatter],
                          decoration: appInput(
                              label: 'আগের ${_kind.balanceLabel} (ঐচ্ছিক, টাকা)',
                              icon: Icons.account_balance_wallet_outlined),
                          validator: _openingError,
                        ),
                      ],
                    ],
                  ),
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
                listenable: _name,
                builder: (context, _) => appPrimaryButton(
                  label: _busy ? 'অপেক্ষা করুন…' : 'সংরক্ষণ করুন',
                  onPressed: _busy || _name.text.trim().isEmpty ? null : _save,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
