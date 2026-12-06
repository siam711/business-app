import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/product_providers.dart';
import '../domain/product.dart';

const stockAdjustReasons = [
  'গণনায় পার্থক্য',
  'নষ্ট বা ক্ষতি',
  'ভুল সংশোধন',
  'অন্যান্য',
];

class StockAdjustScreen extends ConsumerStatefulWidget {
  const StockAdjustScreen({super.key, required this.product});
  final Product product;

  @override
  ConsumerState<StockAdjustScreen> createState() => _StockAdjustScreenState();
}

class _StockAdjustScreenState extends ConsumerState<StockAdjustScreen> {
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController();
  bool _increase = true;
  String? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final milli = parseQuantityToMilli(_qty.text)!;
    final delta = _increase ? milli : -milli;
    final p = widget.product;
    final after = p.stockMilli + delta;
    if (after < 0) {
      setState(() => _error = 'স্টকের চেয়ে বেশি কমানো যাবে না।');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নিশ্চিত করুন'),
        content: Text('${p.name}\n'
            'বর্তমান স্টক: ${formatQuantity(p.stockMilli)} ${p.unit.label}\n'
            '${_increase ? 'বাড়বে' : 'কমবে'}: ${formatQuantity(milli)} ${p.unit.label}\n'
            'নতুন স্টক: ${formatQuantity(after)} ${p.unit.label}\n'
            'কারণ: $_reason\n\n'
            'এই সমন্বয় পরে মোছা যাবে না।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('নিশ্চিত'),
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
      await ref
          .read(productRepositoryProvider)
          .adjustStock(p.id, deltaMilli: delta, reason: _reason!);
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Scaffold(
      appBar: AppBar(title: const Text('স্টক সমন্বয়')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(p.name,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'বর্তমান স্টক: ${formatQuantity(p.stockMilli)} ${p.unit.label}',
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final inc in [true, false])
                      ChoiceChip(
                        label: Text(inc ? 'স্টক বাড়াব' : 'স্টক কমাব'),
                        selected: _increase == inc,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.card,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                            color: _increase == inc
                                ? Colors.white
                                : AppColors.text),
                        onSelected: _busy
                            ? null
                            : (_) => setState(() {
                                  _increase = inc;
                                  _error = null;
                                }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Form(
                  key: _form,
                  child: TextFormField(
                    controller: _qty,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]')),
                    ],
                    decoration: appInput(
                        label: 'পরিমাণ (${p.unit.label})',
                        icon: Icons.numbers),
                    validator: (v) {
                      final m = parseQuantityToMilli(v ?? '');
                      if (m == null) return 'সঠিক পরিমাণ লিখুন';
                      if (m == 0) return 'পরিমাণ শূন্য হতে পারে না';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 20),
                const Text('কারণ',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final r in stockAdjustReasons)
                      ChoiceChip(
                        label: Text(r),
                        selected: _reason == r,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.card,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                            color:
                                _reason == r ? Colors.white : AppColors.text),
                        onSelected: _busy
                            ? null
                            : (_) => setState(() => _reason = r),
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
                listenable: _qty,
                builder: (context, _) => appPrimaryButton(
                  label: _busy ? 'অপেক্ষা করুন…' : 'এগিয়ে যান',
                  onPressed: _busy || _qty.text.trim().isEmpty || _reason == null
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
