import 'package:flutter/material.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/calc_engine.dart';

/// হিসাবের ক্যালকুলেটর।
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _calc = CalcEngine();

  static const _rows = [
    ['C', '⌫', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '-'],
    ['1', '2', '3', '+'],
    ['0', '00', '.', '='],
  ];

  String _show(String s) => toBanglaDigits(s).replaceAll('-', '−');

  @override
  Widget build(BuildContext context) {
    final result = _calc.result;
    return Scaffold(
      appBar: AppBar(title: const Text('হিসাবের ক্যালকুলেটর')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              alignment: Alignment.bottomRight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_calc.input.isEmpty ? '০' : _show(_calc.input),
                      key: const Key('calc_input'),
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 32)),
                  const SizedBox(height: 8),
                  Text(
                    result == null || result == _calc.input ? ' ' : '= ${_show(result)}',
                    key: const Key('calc_result'),
                    style: const TextStyle(
                        fontSize: 22, color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final row in _rows)
                    Row(
                      children: [
                        for (final k in row)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: SizedBox(
                                height: 62,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: k == '='
                                        ? AppColors.primary
                                        : (CalcEngine.operators.contains(k) ||
                                                k == 'C' ||
                                                k == '⌫' ||
                                                k == '%')
                                            ? AppColors.primarySoft
                                            : const Color(0xFFF1F1F1),
                                    foregroundColor: k == '=' ? Colors.white : Colors.black,
                                  ),
                                  onPressed: () => setState(() => _calc.press(k)),
                                  child: Text(_show(k),
                                      style: const TextStyle(fontSize: 22)),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
