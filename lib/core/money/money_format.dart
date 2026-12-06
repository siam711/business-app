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
