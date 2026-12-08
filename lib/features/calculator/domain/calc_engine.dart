/// সাধারণ ক্যালকুলেটরের হিসাব। ভেতরে ইংরেজি অঙ্ক; দেখানোর সময় বাংলা।
/// এটা শুধু দ্রুত হিসাবের জন্য, কোনো লেনদেনের টাকা এখান থেকে সংরক্ষণ হয় না।
class CalcEngine {
  String input = '';

  static const operators = ['+', '-', '×', '÷'];

  /// কী চাপলে ইনপুট বদলায়। কী: 0-9, '.', '00', + - × ÷, '%', 'C', '⌫', '='
  void press(String key) {
    switch (key) {
      case 'C':
        input = '';
      case '⌫':
        if (input.isNotEmpty) input = input.substring(0, input.length - 1);
      case '=':
        final r = result;
        if (r != null) input = r;
      case '+' || '-' || '×' || '÷':
        if (input.isEmpty) {
          if (key == '-') input = '-';
          return;
        }
        final last = input[input.length - 1];
        if (operators.contains(last)) {
          if (input.length == 1) return; // শুধু "-"
          input = input.substring(0, input.length - 1) + key;
        } else {
          input += key;
        }
      case '%':
        if (input.isNotEmpty && RegExp(r'\d$').hasMatch(input)) input += '%';
      case '.':
        final lastNum = RegExp(r'[0-9.%]*$').stringMatch(input) ?? '';
        if (lastNum.contains('.') || lastNum.endsWith('%')) return;
        input += lastNum.isEmpty ? '0.' : '.';
      default: // অঙ্ক, '00'
        if (input.endsWith('%')) return;
        if (key == '00' && !RegExp(r'\d$').hasMatch(input)) return;
        input += key;
    }
    if (input.length > 60) input = input.substring(0, 60);
  }

  /// সম্পূর্ণ ইনপুটের ফল; ইনপুট অসম্পূর্ণ বা ভুল হলে null।
  String? get result {
    if (input.isEmpty) return null;
    var s = input;
    while (s.isNotEmpty && (operators.contains(s[s.length - 1]) || s.endsWith('.'))) {
      s = s.substring(0, s.length - 1);
    }
    if (s.isEmpty || s == '-') return null;
    final v = _Parser(s).parse();
    if (v == null || v.isNaN || v.isInfinite) return null;
    return formatNumber(v);
  }

  static String formatNumber(double v) {
    final r = (v * 1e6).round() / 1e6;
    if (r == r.roundToDouble() && r.abs() < 1e15) return r.round().toString();
    return r
        .toStringAsFixed(6)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

class _Parser {
  _Parser(this.s);
  final String s;
  int i = 0;

  double? parse() {
    final v = _expr();
    return (v == null || i != s.length) ? null : v;
  }

  double? _expr() {
    var v = _term();
    while (v != null && i < s.length && (s[i] == '+' || s[i] == '-')) {
      final op = s[i++];
      final r = _term();
      if (r == null) return null;
      v = op == '+' ? v + r : v - r;
    }
    return v;
  }

  double? _term() {
    var v = _unary();
    while (v != null && i < s.length && (s[i] == '×' || s[i] == '÷')) {
      final op = s[i++];
      final r = _unary();
      if (r == null) return null;
      if (op == '÷' && r == 0) return null;
      v = op == '×' ? v * r : v / r;
    }
    return v;
  }

  double? _unary() {
    if (i < s.length && s[i] == '-') {
      i++;
      final v = _unary();
      return v == null ? null : -v;
    }
    final start = i;
    while (i < s.length && RegExp(r'[0-9.]').hasMatch(s[i])) {
      i++;
    }
    final v = double.tryParse(s.substring(start, i));
    if (v == null) return null;
    if (i < s.length && s[i] == '%') {
      i++;
      return v / 100;
    }
    return v;
  }
}
