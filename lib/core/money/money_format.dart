const _bangla = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

String toBanglaDigits(String input) => input.replaceAllMapped(
      RegExp(r'\d'),
      (m) => _bangla[int.parse(m[0]!)],
    );

/// পয়সা থেকে টাকার লেখা, লাখ-কোটি পদ্ধতিতে কমা সহ।
String formatTaka(int paisa) {
  final value = paisa.abs();
  var taka = (value ~/ 100).toString();
  final poisha = (value % 100).toString().padLeft(2, '0');
  if (taka.length > 3) {
    var head = taka.substring(0, taka.length - 3);
    final parts = <String>[taka.substring(taka.length - 3)];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    parts.insert(0, head);
    taka = parts.join(',');
  }
  final sign = paisa < 0 ? '-' : '';
  return '$sign৳${toBanglaDigits('$taka.$poisha')}';
}

String _toEnglishDigits(String input) {
  var s = input;
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(_bangla[i], '$i');
  }
  return s;
}

/// "১২০.৫০" বা "120.5" থেকে পয়সা (১২০৫০)। ভুল লেখা হলে null।
int? parseTakaToPaisa(String input) {
  final s = _toEnglishDigits(input).replaceAll(RegExp(r'[\s,৳]'), '');
  final m = RegExp(r'^(\d{1,12})(?:\.(\d{1,2}))?$').firstMatch(s);
  if (m == null) return null;
  final frac = (m[2] ?? '').padRight(2, '0');
  return int.parse(m[1]!) * 100 + int.parse(frac);
}

/// "১০.৫" থেকে হাজার ভাগের এককে পরিমাণ (১০৫০০)। ভুল লেখা হলে null।
int? parseQuantityToMilli(String input) {
  final s = _toEnglishDigits(input).replaceAll(RegExp(r'[\s,]'), '');
  final m = RegExp(r'^(\d{1,9})(?:\.(\d{1,3}))?$').firstMatch(s);
  if (m == null) return null;
  final frac = (m[2] ?? '').padRight(3, '0');
  return int.parse(m[1]!) * 1000 + int.parse(frac);
}

/// ১০০০০ → "১০", ১০৫০০ → "১০.৫"; ঋণাত্মক হলে আগে "-"।
String formatQuantity(int milli) {
  final v = milli.abs();
  final whole = v ~/ 1000;
  final frac = (v % 1000).toString().padLeft(3, '0').replaceFirst(RegExp(r'0+$'), '');
  final text = frac.isEmpty ? '$whole' : '$whole.$frac';
  return '${milli < 0 ? '-' : ''}${toBanglaDigits(text)}';
}
