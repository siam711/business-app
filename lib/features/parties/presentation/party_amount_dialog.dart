import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/money/money_format.dart';
import '../../../core/widgets/app_input.dart';

class PartyAmountResult {
  const PartyAmountResult(this.paisa, this.text, this.increase);
  final int paisa;
  final String text;

  /// শুধু সমন্বয়ে: true = বাকি বাড়াও।
  final bool increase;
}

/// টাকার অঙ্ক ও লেখা নেয়; "নিশ্চিত করুন" চাপলে তবেই ফেরত দেয়।
Future<PartyAmountResult?> askPartyAmount(
  BuildContext context, {
  required String title,
  required String textLabel,
  required bool textRequired,
  bool askDirection = false,
  String? hint,
}) {
  return showDialog<PartyAmountResult>(
    context: context,
    builder: (ctx) => _AmountDialog(
      title: title,
      textLabel: textLabel,
      textRequired: textRequired,
      askDirection: askDirection,
      hint: hint,
    ),
  );
}

class _AmountDialog extends StatefulWidget {
  const _AmountDialog({
    required this.title,
    required this.textLabel,
    required this.textRequired,
    required this.askDirection,
    this.hint,
  });
  final String title;
  final String textLabel;
  final bool textRequired;
  final bool askDirection;
  final String? hint;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  final _amount = TextEditingController();
  final _text = TextEditingController();
  bool _increase = true;

  @override
  void dispose() {
    _amount.dispose();
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final paisa = parseTakaToPaisa(_amount.text);
    if (paisa == null || paisa <= 0) return;
    if (widget.textRequired && _text.text.trim().isEmpty) return;
    Navigator.pop(context, PartyAmountResult(paisa, _text.text, _increase));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.hint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(widget.hint!),
              ),
            if (widget.askDirection)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('বাকি বাড়ান'),
                      selected: _increase,
                      onSelected: (_) => setState(() => _increase = true),
                    ),
                    ChoiceChip(
                      label: const Text('বাকি কমান'),
                      selected: !_increase,
                      onSelected: (_) => setState(() => _increase = false),
                    ),
                  ],
                ),
              ),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]')),
              ],
              decoration:
                  appInput(label: 'টাকার অঙ্ক', icon: Icons.payments_outlined),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _text,
              decoration:
                  appInput(label: widget.textLabel, icon: Icons.notes_outlined),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('বাতিল'),
        ),
        FilledButton(onPressed: _submit, child: const Text('নিশ্চিত করুন')),
      ],
    );
  }
}
