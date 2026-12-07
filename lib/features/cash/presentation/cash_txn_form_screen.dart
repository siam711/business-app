import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/cash_providers.dart';
import '../domain/cash_txn.dart';

/// টাকা জমা (deposit) বা খরচ (expense) যোগ করার ফর্ম।
class CashTxnFormScreen extends ConsumerStatefulWidget {
  const CashTxnFormScreen({super.key, required this.kind});
  final CashTxnKind kind;

  @override
  ConsumerState<CashTxnFormScreen> createState() => _CashTxnFormScreenState();
}

class _CashTxnFormScreenState extends ConsumerState<CashTxnFormScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.other;
  bool _busy = false;
  String? _error;

  bool get _isExpense => widget.kind == CashTxnKind.expense;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _paisa {
    final p = parseTakaToPaisa(_amount.text);
    return (p == null || p <= 0) ? null : p;
  }

  Future<void> _save() async {
    final paisa = _paisa!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নিশ্চিত করুন'),
        content: Text('${widget.kind.label}: ${formatTaka(paisa)}'
            '${_isExpense ? '\nখাত: ${_category.label}' : ''}'
            '${_note.text.trim().isEmpty ? '' : '\nনোট: ${_note.text.trim()}'}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('সংরক্ষণ করুন')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(cashRepositoryProvider);
      if (_isExpense) {
        await repo.addExpense(
            amountPaisa: paisa, category: _category, note: _note.text);
      } else {
        await repo.addDeposit(amountPaisa: paisa, note: _note.text);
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
      appBar: AppBar(title: Text(widget.kind.label)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  controller: _amount,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]')),
                  ],
                  decoration: appInput(
                      label: 'টাকার অঙ্ক', icon: Icons.payments_outlined),
                  onChanged: (_) => setState(() {}),
                ),
                if (_isExpense) ...[
                  const SizedBox(height: 16),
                  const Text('খাত'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in ExpenseCategory.values)
                        ChoiceChip(
                          label: Text(c.label),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = c),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: _note,
                  decoration: appInput(
                      label: 'নোট (ঐচ্ছিক)', icon: Icons.notes_outlined),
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
              child: appPrimaryButton(
                label: _busy ? 'অপেক্ষা করুন…' : 'সংরক্ষণ করুন',
                onPressed: _busy || _paisa == null ? null : _save,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
