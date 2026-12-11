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
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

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
    return GestureDetector(
      key: Key('plan_${p.id}'),
      onTap: () => setState(() => _planId = p.id),
      child: Container(
        width: 128,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFDDDDDD),
              width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              height: 24,
              width: double.infinity,
              alignment: Alignment.center,
              color: selected ? AppColors.primarySoft : Colors.transparent,
              child: Text(badge,
                  style: TextStyle(
                      fontSize: 12,
                      color: selected ? AppColors.primary : AppColors.secondaryText)),
            ),
            const SizedBox(height: 8),
            Text(p.name,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(formatTaka(p.pricePaisa),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              color: selected ? AppColors.primarySoft : const Color(0xFFF1F1F1),
              alignment: Alignment.center,
              child: Text('$perDay প্রতিদিন',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.secondaryText)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _benefit(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFFF1F1F4),
              child: Icon(icon, color: AppColors.text)),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ]),
      );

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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('সাবস্ক্রিপশন')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              key: const Key('nextBtn'),
              onPressed: s == null || list == null || list.isEmpty
                  ? null
                  : () => _next(s, list),
              child: const Text('পরবর্তী', style: TextStyle(fontSize: 17)),
            ),
          ),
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
            status.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text(
                  'অবস্থা জানা যায়নি। ইন্টারনেট দেখে নিচে টেনে রিফ্রেশ করুন।',
                  style: TextStyle(color: AppColors.warning)),
              data: (s) => Card(
                color: s.active ? AppColors.primarySoft : AppColors.card,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(s.active ? Icons.workspace_premium : Icons.lock_open_outlined,
                            color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(s.active ? 'সাবস্ক্রিপশন চালু আছে' : 'আপনি ফ্রি ভার্সনে আছেন',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ]),
                      if (s.expiresAt != null) ...[
                        const SizedBox(height: 6),
                        Text(s.active
                            ? 'মেয়াদ শেষ: ${formatDateTimeBn(s.expiresAt!)}'
                            : 'মেয়াদ শেষ হয়েছে: ${formatDateTimeBn(s.expiresAt!)}'),
                      ],
                      const SizedBox(height: 8),
                      Text(
                          s.enforced
                              ? 'পেইড সুবিধা: ক্লাউড ব্যাকআপ নেওয়া। (আগের ব্যাকআপ থেকে ফিরিয়ে আনা সবসময় চলবে।)'
                              : 'এখন সব সুবিধা সবার জন্য খোলা। পরে ক্লাউড ব্যাকআপের মতো কিছু সুবিধা শুধু সাবস্ক্রাইবারদের জন্য হবে।',
                          style: const TextStyle(color: AppColors.secondaryText)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('প্যাকেজ সিলেক্ট করুন',
                style: TextStyle(fontSize: 14, color: AppColors.secondaryText)),
            const SizedBox(height: 10),
            plans.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('প্যাকেজ আনা যায়নি। নিচে টেনে রিফ্রেশ করুন।'),
              data: (list) => SizedBox(
                height: 148,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [for (var i = 0; i < list.length; i++) _planCard(list, i)],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('সাবস্ক্রিপশনের সুবিধা সমূহ',
                style: TextStyle(fontSize: 14, color: AppColors.secondaryText)),
            const SizedBox(height: 6),
            _benefit(Icons.cloud_upload_outlined, 'ক্লাউড ব্যাকআপ: ফোন হারালেও হিসাব থাকবে'),
            _benefit(Icons.event_repeat, 'প্রতিদিন অটো ব্যাকআপ'),
            _benefit(Icons.phonelink_setup, 'নতুন ফোনে এক চাপে হিসাব ফিরিয়ে আনা'),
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
                color: selected ? AppColors.primary : const Color(0xFFDDDDDD),
                width: selected ? 2.5 : 1),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(m.label,
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: enabled ? color : Colors.grey)),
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
            backgroundColor: AppColors.primarySoft,
            child: Icon(Icons.workspace_premium, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Khatazo সাবস্ক্রিপশন',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(widget.plan.name,
                  style: const TextStyle(fontSize: 13, color: AppColors.secondaryText)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: AppColors.primarySoft, borderRadius: BorderRadius.circular(18)),
            child: Text(formatTaka(widget.plan.pricePaisa),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.primary)),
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
