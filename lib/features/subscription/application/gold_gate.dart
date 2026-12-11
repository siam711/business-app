import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/subscription_screen.dart';
import 'subscription_providers.dart';

/// ফ্রি ভার্সনে লক থাকা (গোল্ডের) ফিচারের নাম।
class GoldFeature {
  static const extraBusiness = 'অতিরিক্ত ব্যবসা';
  static const stock = 'স্টক সমন্বয়';
  static const ranking = 'জনপ্রিয় ও কম বিক্রির পণ্য';
  static const groupReminder = 'গ্রুপ তাগাদা';
  static const download = 'রিপোর্ট ডাউনলোড';
}

/// লক-করা ফিচার এখন লক আছে কি না (আইকন দেখাতে)। অবস্থা জানা না গেলে লক ধরা হয় না।
final goldLockedProvider = Provider.autoDispose<bool>((ref) {
  final s = ref.watch(subscriptionStatusProvider).valueOrNull;
  return s != null && !s.canUsePaid;
});

/// ফিচার খোলা যাবে কি না। পেওয়াল বন্ধ বা গোল্ড চালু থাকলে true।
/// লক থাকলে সরাসরি গোল্ড পেজে নিয়ে যায় ও false দেয়।
/// অবস্থা জানা না গেলে (ইন্টারনেট নেই) দোকানির কাজ আটকানো হয় না।
Future<bool> goldOpen(BuildContext context, WidgetRef ref, String feature) async {
  try {
    final s = await ref.read(subscriptionStatusProvider.future);
    if (s.canUsePaid) return true;
  } catch (_) {
    return true;
  }
  if (!context.mounted) return false;
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => SubscriptionScreen(feature: feature)));
  ref.invalidate(subscriptionStatusProvider);
  return false;
}
