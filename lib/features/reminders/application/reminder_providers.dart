import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/reminder_message.dart';
import '../domain/txn_sms.dart';

/// অন্য অ্যাপ (SMS/WhatsApp) খোলে; খুলতে না পারলে false।
typedef UrlOpener = Future<bool> Function(Uri uri);

final urlOpenerProvider = Provider<UrlOpener>((ref) => (uri) async {
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    });

final smsPromptEnabledProvider = StateProvider<bool>((ref) => SmsPrefs.enabled);

/// লেনদেন সংরক্ষণের পর কাস্টমারের নম্বর থাকলে "SMS পাঠান" অপশন দেখায়।
/// SMS যায় আপনার ফোনের মেসেজ অ্যাপ থেকে; "পাঠান" আপনাকেই চাপতে হবে।
void offerCustomerSms({
  required ScaffoldMessengerState messenger,
  required UrlOpener open,
  required bool enabled,
  required String? phone,
  required String message,
}) {
  if (!enabled) return;
  final p = normalizeBdPhone(phone);
  if (p == null) return;
  messenger.showSnackBar(SnackBar(
    content: const Text('সংরক্ষণ হয়েছে'),
    duration: const Duration(seconds: 8),
    action: SnackBarAction(
      label: 'কাস্টমারকে SMS',
      onPressed: () => open(smsUri('+$p', message)),
    ),
  ));
}
