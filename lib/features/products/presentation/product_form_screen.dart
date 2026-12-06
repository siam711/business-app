import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../application/product_providers.dart';
import '../domain/product.dart';

final _decimalFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'));

/// নতুন পণ্য যোগ (product == null) অথবা নাম ও দাম বদল।
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.product});
  final Product? product;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _sale = TextEditingController(
      text: widget.product == null ? '' : _plain(widget.product!.salePricePaisa));
  late final _cost = TextEditingController(
      text: widget.product == null ? '' : _plain(widget.product!.costPricePaisa));
  final _opening = TextEditingController();
  ProductUnit _unit = ProductUnit.piece;
  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.product != null;

  static String _plain(int paisa) {
    final t = '${paisa ~/ 100}.${(paisa % 100).toString().padLeft(2, '0')}';
    return t.endsWith('.00') ? t.substring(0, t.length - 3) : t;
  }

  @override
  void dispose() {
    _name.dispose();
    _sale.dispose();
    _cost.dispose();
    _opening.dispose();
    super.dispose();
  }

  String? _priceError(String? v) =>
      parseTakaToPaisa(v ?? '') == null ? 'সঠিক টাকার অঙ্ক লিখুন' : null;

  String? _openingError(String? v) {
    if ((v ?? '').trim().isEmpty) return null; // ফাঁকা মানে শূন্য
    return parseQuantityToMilli(v!) == null ? 'সঠিক পরিমাণ লিখুন' : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final sale = parseTakaToPaisa(_sale.text)!;
    final cost = parseTakaToPaisa(_cost.text)!;
    final opening =
        _opening.text.trim().isEmpty ? 0 : parseQuantityToMilli(_opening.text)!;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নিশ্চিত করুন'),
        content: Text('পণ্য: ${_name.text.trim()}\n'
            'বিক্রয় মূল্য: ${formatTaka(sale)}\n'
            'ক্রয় মূল্য: ${formatTaka(cost)}'
            '${_isEdit ? '' : '\nশুরুর স্টক: ${formatQuantity(opening)} ${_unit.label}'}'),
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
      final repo = ref.read(productRepositoryProvider);
      if (_isEdit) {
        await repo.update(widget.product!.id,
            name: _name.text, salePricePaisa: sale, costPricePaisa: cost);
      } else {
        await repo.add(
          name: _name.text,
          unit: _unit,
          salePricePaisa: sale,
          costPricePaisa: cost,
          openingStockMilli: opening,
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
      appBar: AppBar(title: Text(_isEdit ? 'পণ্যের তথ্য বদলান' : 'নতুন পণ্য')),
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
                            label: 'পণ্যের নাম', icon: Icons.inventory_2_outlined),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'পণ্যের নাম লিখুন'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _sale,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [_decimalFormatter],
                        decoration: appInput(
                            label: 'বিক্রয় মূল্য (টাকা)', icon: Icons.sell_outlined),
                        validator: _priceError,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _cost,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [_decimalFormatter],
                        decoration: appInput(
                            label: 'ক্রয় মূল্য (টাকা)',
                            icon: Icons.shopping_bag_outlined),
                        validator: _priceError,
                      ),
                      if (!_isEdit) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _opening,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [_decimalFormatter],
                          decoration: appInput(
                              label: 'শুরুর স্টক (ঐচ্ছিক)',
                              icon: Icons.warehouse_outlined),
                          validator: _openingError,
                        ),
                      ],
                    ],
                  ),
                ),
                if (!_isEdit) ...[
                  const SizedBox(height: 20),
                  const Text('একক',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text(
                    'সংরক্ষণের পর একক বদলানো যায় না।',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final u in ProductUnit.values)
                        ChoiceChip(
                          label: Text(u.label),
                          selected: _unit == u,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.card,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                              color: _unit == u ? Colors.white : AppColors.text),
                          onSelected: _busy
                              ? null
                              : (_) => setState(() => _unit = u),
                        ),
                    ],
                  ),
                ],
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
                listenable: Listenable.merge([_name, _sale, _cost]),
                builder: (context, _) => appPrimaryButton(
                  label: _busy ? 'অপেক্ষা করুন…' : 'সংরক্ষণ করুন',
                  onPressed: _busy ||
                          _name.text.trim().isEmpty ||
                          _sale.text.trim().isEmpty ||
                          _cost.text.trim().isEmpty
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
