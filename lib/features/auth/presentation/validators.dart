const _bnDigits = '০১২৩৪৫৬৭৮৯';

/// বাংলা অঙ্ক, স্পেস ও ড্যাশ সরিয়ে ইংরেজি অঙ্কের নম্বর বানায়।
/// +৮৮০১৭১২৩৪৫৬৭৮ বা ০১৭১২-৩৪৫৬৭৮ দুটোই ০১৭১২৩৪৫৬৭৮ হয়।
String normalizePhone(String input) {
  var s = input.trim();
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(_bnDigits[i], '$i');
  }
  s = s.replaceAll(RegExp(r'[\s\-]'), '');
  if (s.startsWith('+88')) s = s.substring(3);
  if (s.startsWith('88') && s.length == 13) s = s.substring(2);
  return s;
}

String? validateName(String? v) {
  if ((v ?? '').trim().isEmpty) return 'আপনার নাম লিখুন';
  return null;
}

String? validatePhone(String? v) {
  final s = normalizePhone(v ?? '');
  if (s.isEmpty) return 'মোবাইল নম্বর লিখুন';
  if (!RegExp(r'^01[3-9][0-9]{8}$').hasMatch(s)) {
    return 'নম্বরটি সঠিক নয় (যেমন ০১৭১২৩৪৫৬৭৮)';
  }
  return null;
}

String? validateEmail(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'ইমেইল লিখুন';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
    return 'ইমেইলটি সঠিক নয়';
  }
  return null;
}

String? validatePassword(String? v) {
  if ((v ?? '').length < 6) return 'পাসওয়ার্ড অন্তত ৬ অক্ষর দিন';
  return null;
}

/// বাংলা অঙ্ক ও ফাঁকা সরিয়ে কোড ইংরেজি অঙ্কে।
String normalizeCode(String input) {
  var s = input.trim();
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(_bnDigits[i], '$i');
  }
  return s.replaceAll(RegExp(r'\s'), '');
}

String? validateResetCode(String? v) {
  final s = normalizeCode(v ?? '');
  if (s.isEmpty) return 'ইমেইলে পাওয়া কোড লিখুন';
  if (!RegExp(r'^[0-9]{6,10}$').hasMatch(s)) return 'কোডটি সঠিক নয়';
  return null;
}
