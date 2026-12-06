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
