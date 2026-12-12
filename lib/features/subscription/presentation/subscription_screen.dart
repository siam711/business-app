import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../auth/presentation/validators.dart';
import '../application/subscription_providers.dart';
import '../domain/subscription.dart';

String paymentErrorText(Object e) {
  if (e is SocketException) return 'ইন্টারনেট নেই। সংযোগ দেখে আবার চেষ্টা করুন।';
  if (e is PostgrestException) {
    switch (e.code) {
      case '23505':
        return 'এই ট্রানজ্যাকশন আইডি আগেই ব্যবহার হয়েছে। সঠিক আইডি দিন।';
      case '54000':
        return 'আপনার ৩টি অনুরোধ যাচাইয়ের অপেক্ষায় আছে। যাচাই হলে আবার দিন।';
      case '23514':
        return 'নম্বর বা ট্রানজ্যাকশন আইডি সঠিক নয়। আবার দেখুন।';
      case '22023':
        return 'প্ল্যানটি এখন চালু নেই। পাতাটি আবার খুলুন।';
    }
  }
  return 'অনুরোধ পাঠানো যায়নি। আবার চেষ্টা করুন।';
}

/// সাবস্ক্রিপশন নেওয়া: প্যাকেজ বাছা → পরবর্তী → মাধ্যম (বিকাশ/নগদ) → টাকা পাঠিয়ে নম্বর ও TrxID দিয়ে কনফার্ম
/// → "যাচাই হচ্ছে" পপআপ → মালিক অনুমোদন করলে চালু।
const _goldDark = Color(0xFFE2126D);
const _goldMid = Color(0xFFE2126D);
const _goldLight = Color(0xFFF58AB8);
const _goldCream = Color(0xFFFDE8F1);
const _pinkEnd = Color(0xFFF0508F);

/// প্যাকেজ অনুযায়ী লেনদেন মেসেজের সংখ্যা (মাস → সংখ্যা)।
int? messageQuota(int months) => switch (months) { 1 => 25, 3 => 75, 12 => 350, _ => null };

class SubscriptionScreen extends ConsumerStatefulWidget {
  /// [feature]: কোন লক-করা ফিচারে চাপ দিয়ে এখানে আসা হয়েছে (বার্তা দেখাতে)।
  const SubscriptionScreen({super.key, this.feature});
  final String? feature;

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  String? _planId;

  String _badge(List<SubscriptionPlan> plans, int i) {
    if (i == 0) return 'রেগুলার';
    if (i == plans.length - 1) return 'বেস্ট ডিল';
    if (i == 1) return 'পপুলার';
    return '';
  }

  Widget _planCard(List<SubscriptionPlan> plans, int i) {
    final p = plans[i];
    final selected = (_planId ?? plans.first.id) == p.id;
    final perDay = formatTaka((p.pricePaisa / (p.months * 30)).round());
    final badge = _badge(plans, i);
    return Expanded(
      child: GestureDetector(
        key: Key('plan_${p.id}'),
        onTap: () => setState(() => _planId = p.id),
        child: Container(
          margin: EdgeInsets.only(right: i == plans.length - 1 ? 0 : 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? _goldDark : const Color(0xFFE3E3E3),
                width: selected ? 1.6 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                height: 22,
                width: double.infinity,
                alignment: Alignment.center,
                color: selected ? _goldMid : const Color(0xFFEDEDED),
                child: Text(badge,
                    style: TextStyle(
                        fontSize: 11,
                        color: selected ? Colors.white : AppColors.secondaryText)),
              ),
              const SizedBox(height: 12),
              Text(p.name,
                  style: TextStyle(
                      fontSize: 14.5,
                      color: selected ? Colors.black : AppColors.secondaryText)),
              const SizedBox(height: 4),
              Text(formatTaka(p.pricePaisa),
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.black : AppColors.secondaryText)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6),
                color: selected ? _goldCream : const Color(0xFFEDEDED),
                alignment: Alignment.center,
                child: Text('$perDay প্রতিদিন',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.secondaryText)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _benefit(IconData icon, String title, String sub) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFF1F1F4),
              child: Icon(icon, size: 22, color: AppColors.text)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 1),
              Text(sub,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.secondaryText)),
            ]),
          ),
        ]),
      );

  void _compare() {
    Widget row(String name, String free, String gold, {bool head = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Expanded(
                flex: 5,
                child: Text(name,
                    style: TextStyle(
                        fontSize: 12.5, fontWeight: head ? FontWeight.w800 : FontWeight.w500))),
            Expanded(
                flex: 2,
                child: Text(free,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12.5, fontWeight: head ? FontWeight.w800 : FontWeight.w500))),
            Expanded(
                flex: 2,
                child: Text(gold,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: head ? FontWeight.w800 : FontWeight.w700,
                        color: head ? _goldDark : Colors.black))),
          ]),
        );
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('ফ্রি ও গোল্ডের পার্থক্য',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            row('সুবিধা', 'ফ্রি', 'গোল্ড', head: true),
            const Divider(height: 1),
            row('বিক্রি, কেনা, বাকি, নগদ খাতা', '✓', '✓'),
            row('কাস্টমার যোগ', '৩০ জন', 'যত খুশি'),
            row('জনপ্রিয় পণ্য', '✗', '✓'),
            row('কম বিক্রি পণ্য', '✗', '✓'),
            row('ব্যবসার পরিকল্পনা', '✗', '✓'),
            row('লেনদেন মেসেজ', '✗', '২৫-৩৫০টি'),
            row('ক্লাউড ব্যাকআপ', '✗', '✓'),
            row('আগের ব্যাকআপ ফিরিয়ে আনা', '✓', '✓'),
          ]),
        ),
      ),
    );
  }

  Future<void> _next(SubscriptionStatus s, List<SubscriptionPlan> plans) async {
    final plan = plans.firstWhere((p) => p.id == (_planId ?? plans.first.id));
    final trx = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _PaySheet(plan: plan, status: s),
    );
    ref.invalidate(myPaymentRequestsProvider);
    if (trx == null || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      builder: (_) => _WaitSheet(trxId: trx),
    );
    ref.invalidate(subscriptionStatusProvider);
    ref.invalidate(myPaymentRequestsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(subscriptionStatusProvider);
    final plans = ref.watch(subscriptionPlansProvider);
    final reqs = ref.watch(myPaymentRequestsProvider);
    final s = status.valueOrNull;
    final list = plans.valueOrNull;
    final selMonths = (list == null || list.isEmpty)
        ? null
        : list.firstWhere((p) => p.id == (_planId ?? list.first.id), orElse: () => list.first).months;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Khatazo গোল্ড কিনুন',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
        actions: [
          IconButton(
              key: const Key('infoBtn'),
              tooltip: 'পার্থক্য দেখুন',
              onPressed: _compare,
              icon: const Icon(Icons.info_outline)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Opacity(
              opacity: s == null || list == null || list.isEmpty ? 0.5 : 1,
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  height: 46,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(26)),
                    gradient: LinearGradient(colors: [_goldMid, _pinkEnd]),
                  ),
                  child: InkWell(
                    key: const Key('nextBtn'),
                    borderRadius: BorderRadius.circular(26),
                    onTap: s == null || list == null || list.isEmpty
                        ? null
                        : () => _next(s, list),
                    child: const Center(
                        child: Text('পরবর্তী',
                            style: TextStyle(fontSize: 14, color: Colors.white))),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text('পেমেন্ট যাচাই হলে গোল্ড চালু হবে।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.5, color: AppColors.secondaryText)),
          ]),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(subscriptionStatusProvider);
          ref.invalidate(subscriptionPlansProvider);
          ref.invalidate(myPaymentRequestsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.feature != null)
              Container(
                key: const Key('lockBanner'),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: _goldCream, borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.lock_outline, size: 20, color: _goldDark),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('"${widget.feature}" গোল্ডের সুবিধা। গোল্ড নিলে এটি খুলে যাবে।',
                        style: const TextStyle(fontSize: 12.5)),
                  ),
                ]),
              ),
            status.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text(
                  'অবস্থা জানা যায়নি। ইন্টারনেট দেখে নিচে টেনে রিফ্রেশ করুন।',
                  style: TextStyle(color: AppColors.warning, fontSize: 12.5)),
              data: (s) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: s.active ? _goldCream : const Color(0xFFF6F6F6),
                    borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(s.active ? Icons.workspace_premium : Icons.lock_open_outlined,
                          size: 20, color: _goldDark),
                      const SizedBox(width: 8),
                      Text(s.active ? 'সাবস্ক্রিপশন চালু আছে' : 'আপনি ফ্রি ভার্সনে আছেন',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    ]),
                    if (s.expiresAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                          s.active
                              ? 'মেয়াদ শেষ: ${formatDateTimeBn(s.expiresAt!)}'
                              : 'মেয়াদ শেষ হয়েছে: ${formatDateTimeBn(s.expiresAt!)}',
                          style: const TextStyle(fontSize: 12)),
                    ],
                    if (!s.enforced) ...[
                      const SizedBox(height: 4),
                      const Text(
                          'এখন সব সুবিধা সবার জন্য খোলা। পরে নিচের সুবিধাগুলো শুধু গোল্ড সাবস্ক্রাইবারদের জন্য হবে।',
                          style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Khatazo গোল্ড প্যাকেজ সিলেক্ট করুন',
                style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
            const SizedBox(height: 10),
            plans.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('প্যাকেজ আনা যায়নি। নিচে টেনে রিফ্রেশ করুন।'),
              data: (list) => SizedBox(
                height: 128,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (var i = 0; i < list.length; i++) _planCard(list, i)],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Khatazo গোল্ড-এর সুবিধা সমূহ',
                style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
            const SizedBox(height: 6),
            _benefit(Icons.leaderboard_outlined, 'জনপ্রিয় পণ্য',
                'কোন পণ্য সবচেয়ে বেশি বিক্রি হচ্ছে, এক নজরে'),
            _benefit(Icons.trending_down, 'কম বিক্রি পণ্য',
                'কোন পণ্য পড়ে আছে, সেটা জেনে সিদ্ধান্ত নিন'),
            _benefit(Icons.flag_outlined, 'ব্যবসার পরিকল্পনা',
                'লক্ষ্য ঠিক করুন ও অগ্রগতি দেখুন'),
            _benefit(Icons.groups_outlined, 'আনলিমিটেড কাস্টমার',
                'ফ্রি-তে ৩০ জন পর্যন্ত, গোল্ডে যত খুশি'),
            if (selMonths != null && messageQuota(selMonths) != null)
              _benefit(Icons.sms_outlined,
                  '${toBanglaDigits('${messageQuota(selMonths)}')}টি লেনদেন মেসেজ',
                  'টাকার লেনদেনের মেসেজ সরাসরি গ্রাহকের ফোনে (অটো SMS সেবা চালু হলে)'),
            _benefit(Icons.cloud_upload_outlined, 'ক্লাউড ব্যাকআপ',
                'প্রতি ৪ ঘণ্টায় অটো ব্যাকআপ, ফোন হারালেও হিসাব থাকবে'),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                key: const Key('compareLink'),
                onTap: _compare,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text('ফ্রি ও গোল্ডের পার্থক্য দেখুন',
                      style: TextStyle(
                          fontSize: 12.5, decoration: TextDecoration.underline)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('আমার অনুরোধ',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            reqs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('তালিকা আনা যায়নি।'),
              data: (list) => list.isEmpty
                  ? const Text('এখনো কোনো অনুরোধ নেই।',
                      style: TextStyle(color: AppColors.secondaryText))
                  : Column(children: [
                      for (final r in list)
                        Card(
                          color: AppColors.card,
                          child: ListTile(
                            leading: Icon(
                                switch (r.status) {
                                  PaymentStatus.pending => Icons.hourglass_top,
                                  PaymentStatus.approved => Icons.check_circle,
                                  PaymentStatus.rejected => Icons.cancel,
                                },
                                color: switch (r.status) {
                                  PaymentStatus.pending => AppColors.secondaryText,
                                  PaymentStatus.approved => AppColors.success,
                                  PaymentStatus.rejected => AppColors.warning,
                                }),
                            title: Text('${r.planName} · ${formatTaka(r.amountPaisa)}'),
                            subtitle: Text(
                                '${r.method.label} · ${r.trxId}\n${formatDateTimeBn(r.createdAt)}'
                                '${switch (r.status) {
                                  PaymentStatus.pending => '\nযাচাইয়ের অপেক্ষায়',
                                  PaymentStatus.approved => '\nচালু হয়েছে',
                                  PaymentStatus.rejected =>
                                    '\nবাতিল${r.rejectReason == null ? '' : ': ${r.rejectReason}'}',
                                }}'),
                            isThreeLine: true,
                          ),
                        ),
                    ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// নিচ থেকে ওঠা পপআপ: ধাপ ১ মাধ্যম বাছা, ধাপ ২ কীভাবে পেমেন্ট করবেন + নম্বর ও TrxID।
class _PaySheet extends ConsumerStatefulWidget {
  const _PaySheet({required this.plan, required this.status});
  final SubscriptionPlan plan;
  final SubscriptionStatus status;

  @override
  ConsumerState<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<_PaySheet> {
  final _sender = TextEditingController();
  final _trx = TextEditingController();
  PayMethod? _method;
  bool _second = false;
  bool _busy = false;
  String? _senderErr;
  String? _trxErr;
  String? _err;

  @override
  void dispose() {
    _sender.dispose();
    _trx.dispose();
    super.dispose();
  }

  String _number(PayMethod m) =>
      m == PayMethod.bkash ? widget.status.bkashNumber : widget.status.nagadNumber;

  Widget _methodCard(PayMethod m) {
    final enabled = _number(m).isNotEmpty;
    final selected = _method == m;
    final color = m == PayMethod.bkash ? const Color(0xFFE2136E) : const Color(0xFFF6921E);
    return Expanded(
      child: GestureDetector(
        key: Key('method_${m.code}'),
        onTap: enabled ? () => setState(() => _method = m) : null,
        child: Container(
          height: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? _goldDark : const Color(0xFFDDDDDD),
                width: selected ? 2.5 : 1),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Opacity(
              opacity: enabled ? 1 : 0.4,
              child: Image.asset(
                'assets/images/${m.code}.png',
                height: 40,
                semanticLabel: m.label,
                errorBuilder: (_, __, ___) => Text(m.label,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: enabled ? color : Colors.grey)),
              ),
            ),
            if (!enabled)
              const Text('এখন চালু নেই',
                  style: TextStyle(fontSize: 11, color: AppColors.secondaryText)),
          ]),
        ),
      ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Row(children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: _goldCream,
            child: Icon(Icons.workspace_premium, color: _goldDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Khatazo গোল্ড',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(widget.plan.name,
                  style: const TextStyle(fontSize: 13, color: AppColors.secondaryText)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: _goldLight, borderRadius: BorderRadius.circular(18)),
            child: Text(formatTaka(widget.plan.pricePaisa),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ]),
      );

  Future<void> _confirm() async {
    final sender = normalizeCode(_sender.text);
    final trx = _trx.text.trim().toUpperCase().replaceAll(RegExp(r'\s'), '');
    setState(() {
      _senderErr = RegExp(r'^01[3-9][0-9]{8}$').hasMatch(sender)
          ? null
          : 'যে নম্বর থেকে টাকা পাঠিয়েছেন, ১১ অঙ্কের সেই নম্বর দিন';
      _trxErr = RegExp(r'^[A-Z0-9]{6,20}$').hasMatch(trx)
          ? null
          : 'ট্রানজ্যাকশন আইডি (TrxID) ৬-২০ অক্ষরের হবে, যেমন 8N7A6D5E';
      _err = null;
    });
    if (_senderErr != null || _trxErr != null) return;
    setState(() => _busy = true);
    try {
      await ref.read(subscriptionRepositoryProvider).submit(
          planId: widget.plan.id, method: _method!, senderNumber: sender, trxId: trx);
      if (mounted) Navigator.of(context).pop(trx);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = paymentErrorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    final noNumber = widget.status.bkashNumber.isEmpty && widget.status.nagadNumber.isEmpty;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: inset),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _header(),
          const Divider(height: 1),
          if (!_second) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: const Text('পেমেন্টের মাধ্যম সিলেক্ট করি',
                    style: TextStyle(fontSize: 14, color: AppColors.secondaryText)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                _methodCard(PayMethod.bkash),
                const SizedBox(width: 12),
                _methodCard(PayMethod.nagad),
              ]),
            ),
            if (noNumber)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Text('পেমেন্টের নম্বর এখনো চালু হয়নি। সাপোর্টে জানান।',
                    style: TextStyle(color: AppColors.warning)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  key: const Key('methodNext'),
                  style: FilledButton.styleFrom(backgroundColor: _goldMid, foregroundColor: Colors.white),
                  onPressed: _method == null ? null : () => setState(() => _second = true),
                  child: const Text('পরবর্তী', style: TextStyle(fontSize: 17)),
                ),
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${_method!.label}-এ কীভাবে পেমেন্ট করবেন',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('১. ${_method!.label} অ্যাপ খুলে "Send Money" চাপুন।'),
                const SizedBox(height: 4),
                Text('২. নিচের নম্বরে ঠিক ${formatTaka(widget.plan.pricePaisa)} পাঠান:'),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.only(left: 14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Expanded(
                      child: Text(toBanglaDigits(_number(_method!)),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ),
                    IconButton(
                      key: const Key('copyNumber'),
                      tooltip: 'নম্বর কপি',
                      icon: const Icon(Icons.copy, size: 20),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: _number(_method!)));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('নম্বর কপি হয়েছে')));
                        }
                      },
                    ),
                  ]),
                ),
                const Text(
                    '৩. টাকা পাঠানোর পর SMS-এ পাওয়া ট্রানজ্যাকশন আইডি (TrxID) আর আপনার নম্বর নিচে লিখুন।'),
                if (widget.status.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(widget.status.note,
                      style: const TextStyle(color: AppColors.secondaryText)),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _sender,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                      labelText: 'যে নম্বর থেকে টাকা পাঠিয়েছেন',
                      border: const OutlineInputBorder(),
                      errorText: _senderErr),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _trx,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                      labelText: 'ট্রানজ্যাকশন আইডি (TrxID)',
                      border: const OutlineInputBorder(),
                      errorText: _trxErr),
                ),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_err!,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: AppColors.warning)),
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    key: const Key('confirmPay'),
                    style: FilledButton.styleFrom(backgroundColor: _goldMid, foregroundColor: Colors.white),
                    onPressed: _busy ? null : _confirm,
                    child: Text(_busy ? 'পাঠানো হচ্ছে...' : 'কনফার্ম করুন',
                        style: const TextStyle(fontSize: 17)),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: _busy ? null : () => setState(() => _second = false),
                    child: const Text('পিছনে যান'),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// "দয়া করে অপেক্ষা করুন, আপনার পেমেন্ট যাচাই হচ্ছে": মালিক অনুমোদন/বাতিল করলে নিজে থেকেই বদলে যায়।
class _WaitSheet extends ConsumerStatefulWidget {
  const _WaitSheet({required this.trxId});
  final String trxId;

  @override
  ConsumerState<_WaitSheet> createState() => _WaitSheetState();
}

class _WaitSheetState extends ConsumerState<_WaitSheet> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(ref.read(paymentPollIntervalProvider), (_) {
      ref.invalidate(myPaymentRequestsProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(myPaymentRequestsProvider).valueOrNull ?? const [];
    final mine = list.where((r) => r.trxId == widget.trxId).firstOrNull;
    final status = mine?.status ?? PaymentStatus.pending;
    if (status != PaymentStatus.pending) _timer?.cancel();
    final (icon, color, title, sub) = switch (status) {
      PaymentStatus.approved => (
          Icons.check_circle,
          AppColors.success,
          'পেমেন্ট যাচাই হয়েছে',
          'আপনার সাবস্ক্রিপশন চালু হয়েছে। ধন্যবাদ!'
        ),
      PaymentStatus.rejected => (
          Icons.cancel,
          AppColors.warning,
          'পেমেন্ট যাচাই করা যায়নি',
          mine?.rejectReason == null
              ? 'সঠিক তথ্য দিয়ে আবার চেষ্টা করুন বা সাপোর্টে জানান।'
              : 'কারণ: ${mine!.rejectReason}'
        ),
      PaymentStatus.pending => (
          Icons.hourglass_top,
          AppColors.primary,
          'দয়া করে অপেক্ষা করুন',
          'আপনার পেমেন্ট যাচাই হচ্ছে।'
        ),
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (status == PaymentStatus.pending)
            const SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(strokeWidth: 4))
          else
            Icon(icon, color: color, size: 52),
          const SizedBox(height: 18),
          Text(title,
              key: const Key('waitTitle'),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(sub, textAlign: TextAlign.center),
          if (status == PaymentStatus.pending) ...[
            const SizedBox(height: 6),
            const Text(
                'যাচাই হলে সাবস্ক্রিপশন নিজে থেকেই চালু হবে। চাইলে এই পপআপ বন্ধ করে অ্যাপ ব্যবহার করতে পারেন।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: status == PaymentStatus.pending
                ? OutlinedButton(
                    key: const Key('waitClose'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('বন্ধ করুন'))
                : FilledButton(
                    key: const Key('waitClose'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('ঠিক আছে')),
          ),
        ]),
      ),
    );
  }
}
