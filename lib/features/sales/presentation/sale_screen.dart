import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_input.dart';
import '../../business/application/business_providers.dart';
import '../../parties/application/party_providers.dart';
import '../../parties/domain/party.dart';
import '../../products/application/product_providers.dart';
import '../../products/domain/product.dart';
import '../../reminders/application/reminder_providers.dart';
import '../../reminders/domain/reminder_message.dart';
import '../../reminders/domain/txn_sms.dart';
import '../application/sales_providers.dart';
import '../domain/sale.dart';

final _decimal = FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'));

class _Line {
  _Line(this.product)
      : qty = TextEditingController(text: '১'),
        price = TextEditingController(
            text: toBanglaDigits((product.salePricePaisa / 100)
                .toStringAsFixed(2)
                .replaceFirst(RegExp(r'\.?0+$'), '')));
  final Product product;
  final TextEditingController qty;
  final TextEditingController price;

  int? get qtyMilli => parseQuantityToMilli(qty.text);
  int? get pricePaisa => parseTakaToPaisa(price.text);
  int? get total {
    final q = qtyMilli, p = pricePaisa;
    if (q == null || p == null) return null;
    return saleLineTotal(p, q);
  }

  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

class SaleScreen extends ConsumerStatefulWidget {
  const SaleScreen({super.key});

  @override
  ConsumerState<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends ConsumerState<SaleScreen> {
  final _lines = <_Line>[];
  final _paid = TextEditingController();
  bool _paidEdited = false;
  Party? _customer;
  bool _busy = false;
  String? _serverError;

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    _paid.dispose();
    super.dispose();
  }

  int get _total => _lines.fold(0, (a, l) => a + (l.total ?? 0));

  int? get _paidPaisa {
    if (!_paidEdited) return _total;
    if (_paid.text.trim().isEmpty) return 0;
    return parseTakaToPaisa(_paid.text);
  }

  void _syncPaid() {
    if (!_paidEdited) {
      _paid.text = toBanglaDigits((_total / 100)
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'\.?0+$'), ''));
    }
  }

  /// null মানে সব ঠিক।
  String? get _problem {
    if (_lines.isEmpty) return 'পণ্য যোগ করুন';
    for (final l in _lines) {
      final q = l.qtyMilli;
      if (q == null || q <= 0 || l.pricePaisa == null) {
        return '"${l.product.name}"-এর পরিমাণ বা দাম ঠিক নয়';
      }
      if (q > l.product.stockMilli) {
        return '"${l.product.name}"-এর স্টক যথেষ্ট নেই '
            '(আছে: ${formatQuantity(l.product.stockMilli)})';
      }
    }
    final paid = _paidPaisa;
    if (paid == null) return 'পরিশোধের অঙ্ক ঠিক নয়';
    if (paid > _total) return 'পরিশোধ মোটের চেয়ে বেশি হতে পারে না';
    if (_total - paid > 0 && _customer == null) {
      return 'বাকিতে বিক্রির জন্য কাস্টমার বাছাই করুন';
    }
    return null;
  }

  Future<void> _addProduct() async {
    final picked = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ProductPicker(
        exclude: {for (final l in _lines) l.product.id},
      ),
    );
    if (picked == null) return;
    setState(() {
      _lines.add(_Line(picked));
      _syncPaid();
    });
  }

  Future<void> _pickCustomer() async {
    final r = await showDialog<_CustomerChoice>(
      context: context,
      builder: (ctx) => const _CustomerPicker(),
    );
    if (r == null) return;
    setState(() => _customer = r.party);
  }

  Future<void> _save() async {
    final paid = _paidPaisa!;
    final due = _total - paid;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('বিক্রি নিশ্চিত করুন'),
        content: Text(
          '${_lines.length}টি পণ্য\n'
          'মোট: ${formatTaka(_total)}\n'
          'পরিশোধ (নগদ): ${formatTaka(paid)}\n'
          '${due > 0 ? 'বাকি: ${formatTaka(due)} (${_customer?.name})\n' : ''}'
          'ক্রেতা: ${_customer?.name ?? 'নগদ ক্রেতা'}',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('নিশ্চিত করুন')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _busy = true;
      _serverError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final opener = ref.read(urlOpenerProvider);
    final smsOn = ref.read(smsPromptEnabledProvider);
    final bizName = ref.read(myBusinessProvider).valueOrNull?.name ?? 'আমাদের দোকান';
    final cust = _customer;
    try {
      await ref.read(salesRepositoryProvider).confirmSale(
            partyId: _customer?.id,
            lines: [
              for (final l in _lines)
                SaleLineInput(
                  productId: l.product.id,
                  qtyMilli: l.qtyMilli!,
                  unitPricePaisa: l.pricePaisa!,
                ),
            ],
            paidPaisa: paid,
          );
      if (cust != null && cust.phone != null) {
        offerCustomerSms(
          messenger: messenger,
          open: opener,
          enabled: smsOn,
          phone: cust.phone,
          message: saleSms(
            name: cust.name,
            business: bizName,
            totalPaisa: _total,
            paidPaisa: paid,
            balanceAfterPaisa: cust.balancePaisa + due,
          ),
        );
      }
      if (cust == null || cust.phone == null || !smsOn || normalizeBdPhone(cust.phone) == null) {
        messenger.showSnackBar(const SnackBar(content: Text('বিক্রি সংরক্ষণ হয়েছে')));
      }
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) setState(() => _serverError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    final paid = _paidPaisa ?? 0;
    final due = _total - paid;
    return Scaffold(
      appBar: AppBar(title: const Text('বিক্রি করুন')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: AppColors.card,
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.person_outline,
                        color: AppColors.darkOrange),
                    title: Text(_customer?.name ?? 'নগদ ক্রেতা'),
                    subtitle: const Text('ক্রেতা বদলাতে চাপুন'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pickCustomer,
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _lines.length; i++) _lineCard(i),
                OutlinedButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add),
                  label: const Text('পণ্য যোগ করুন'),
                ),
                const SizedBox(height: 16),
                Card(
                  color: AppColors.card,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _row('মোট', formatTaka(_total), bold: true),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _paid,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [_decimal],
                          decoration: appInput(
                              label: 'এখন কত টাকা পেলেন (নগদ)',
                              icon: Icons.payments_outlined),
                          onChanged: (_) => setState(() => _paidEdited = true),
                        ),
                        const SizedBox(height: 10),
                        _row('বাকি', formatTaka(due < 0 ? 0 : due),
                            color: due > 0 ? AppColors.warning : null),
                      ],
                    ),
                  ),
                ),
                if (_serverError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_serverError!,
                        style: const TextStyle(color: AppColors.warning)),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (problem != null && _lines.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(problem,
                          style: const TextStyle(color: AppColors.warning)),
                    ),
                  appPrimaryButton(
                    label: _busy ? 'অপেক্ষা করুন…' : 'বিক্রি নিশ্চিত করুন',
                    onPressed: _busy || problem != null ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value,
              style: TextStyle(
                  fontSize: bold ? 20 : 15,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  color: color)),
        ],
      );

  Widget _lineCard(int i) {
    final l = _lines[i];
    return Card(
      color: AppColors.card,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l.product.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                IconButton(
                  tooltip: 'সরান',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _lines.removeAt(i).dispose();
                    _syncPaid();
                  }),
                ),
              ],
            ),
            Text('স্টক: ${formatQuantity(l.product.stockMilli)} '
                '${l.product.unit.label}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.secondaryText)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: l.qty,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [_decimal],
                    decoration: appInput(label: 'পরিমাণ (${l.product.unit.label})'),
                    onChanged: (_) => setState(_syncPaid),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: l.price,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    inputFormatters: [_decimal],
                    decoration: appInput(label: 'একক দাম (৳)'),
                    onChanged: (_) => setState(_syncPaid),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                  l.total == null ? '—' : 'মোট ${formatTaka(l.total!)}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductPicker extends ConsumerWidget {
  const _ProductPicker({required this.exclude});
  final Set<String> exclude;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(productsProvider).valueOrNull ?? [];
    final shown = list.where((p) => !exclude.contains(p.id)).toList();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: shown.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(32),
                child: Text('বিক্রির জন্য আর কোনো পণ্য নেই। আগে পণ্য যোগ করুন।',
                    textAlign: TextAlign.center),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final p in shown)
                    ListTile(
                      title: Text(p.name),
                      subtitle: Text(
                          'স্টক: ${formatQuantity(p.stockMilli)} ${p.unit.label} · '
                          'দাম: ${formatTaka(p.salePricePaisa)}'),
                      enabled: p.stockMilli > 0,
                      trailing: p.stockMilli > 0 ? null : const Text('স্টক নেই'),
                      onTap: () => Navigator.pop(context, p),
                    ),
                ],
              ),
      ),
    );
  }
}

class _CustomerChoice {
  const _CustomerChoice(this.party);
  final Party? party;
}

class _CustomerPicker extends ConsumerWidget {
  const _CustomerPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(partiesProvider(PartyKind.customer)).valueOrNull ?? [];
    return SimpleDialog(
      title: const Text('ক্রেতা বাছাই করুন'),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, const _CustomerChoice(null)),
          child: const Text('নগদ ক্রেতা (কেউ নয়)'),
        ),
        for (final p in list)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, _CustomerChoice(p)),
            child: Text(p.name),
          ),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('বাকিতে বিক্রির জন্য আগে কাস্টমার যোগ করুন।',
                style: TextStyle(color: AppColors.secondaryText)),
          ),
      ],
    );
  }
}
