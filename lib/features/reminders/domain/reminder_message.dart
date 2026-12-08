import '../../../core/money/money_format.dart';

/// বাংলাদেশি মোবাইল নম্বর → আন্তর্জাতিক ফরম্যাট (শুধু অঙ্ক, যেমন 8801712345678)।
/// ভুল নম্বর হলে null।
String? normalizeBdPhone(String? raw) {
  if (raw == null) return null;
  var d = raw.replaceAll(RegExp(r'[^0-9০-৯]'), '');
  const bn = '০১২৩৪৫৬৭৮৯';
  for (var i = 0; i < 10; i++) {
    d = d.replaceAll(bn[i], '$i');
  }
  if (d.startsWith('880')) d = d.substring(2);
  if (d.length == 11 && RegExp(r'^01[3-9]\d{8}$').hasMatch(d)) return '88$d';
  return null;
}

String reminderMessage({
  required String partyName,
  required String businessName,
  required int duePaisa,
}) =>
    'আসসালামু আলাইকুম $partyName, $businessName থেকে জানাচ্ছি, '
    'আপনার কাছে আমাদের ${formatTaka(duePaisa)} বাকি আছে। '
    'অনুগ্রহ করে সুবিধামতো পরিশোধ করবেন। ধন্যবাদ।';

Uri smsUri(String phone, String message) =>
    Uri.parse('sms:$phone?body=${Uri.encodeComponent(message)}');

Uri whatsappUri(String intlPhone, String message) => Uri.parse(
    'https://wa.me/$intlPhone?text=${Uri.encodeComponent(message)}');
