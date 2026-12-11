import 'dart:convert';

import '../../../core/money/money_format.dart';
import '../../../core/storage/local_cache.dart';

String saleSms({
  required String name,
  required String business,
  required int totalPaisa,
  required int paidPaisa,
  required int balanceAfterPaisa,
}) {
  final due = totalPaisa - paidPaisa;
  final b = StringBuffer('আসসালামু আলাইকুম $name, $business থেকে ${formatTaka(totalPaisa)} টাকার কেনাকাটার জন্য ধন্যবাদ। ');
  b.write('পরিশোধ ${formatTaka(paidPaisa)}');
  if (due > 0) b.write(', বাকি ${formatTaka(due)}');
  b.write('।');
  if (balanceAfterPaisa > 0) b.write(' আপনার মোট বাকি ${formatTaka(balanceAfterPaisa)}।');
  return b.toString();
}

String paymentSms({
  required String name,
  required String business,
  required int amountPaisa,
  required int balanceAfterPaisa,
}) {
  final b = StringBuffer(
      'আসসালামু আলাইকুম $name, $business-এ আপনার ${formatTaka(amountPaisa)} জমা পেয়েছি, ধন্যবাদ।');
  b.write(balanceAfterPaisa > 0
      ? ' আপনার বাকি আছে ${formatTaka(balanceAfterPaisa)}।'
      : ' আপনার কাছে আর কিছু বাকি নেই।');
  return b.toString();
}

String creditSms({
  required String name,
  required String business,
  required int amountPaisa,
  required int balanceAfterPaisa,
}) =>
    'আসসালামু আলাইকুম $name, $business-এ আপনার নামে ${formatTaka(amountPaisa)} বাকি যোগ হয়েছে। '
    'আপনার মোট বাকি ${formatTaka(balanceAfterPaisa)}।';

/// "লেনদেনের পর SMS-এর অপশন" সেটিং, ফোনেই রাখা হয়। ডিফল্টে চালু।
class SmsPrefs {
  static const _name = 'smsprompt';
  static bool get enabled {
    try {
      final raw = LocalCache.read(_name);
      if (raw == null) return true;
      return (jsonDecode(raw) as Map)['enabled'] != false;
    } catch (_) {
      return true;
    }
  }

  static set enabled(bool v) => LocalCache.write(_name, jsonEncode({'enabled': v}));
}
