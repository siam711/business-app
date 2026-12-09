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

/// সাবস্ক্রিপশন নেওয়া: প্ল্যান বাছা → বিকাশ/নগদে টাকা পাঠানো → ট্রানজ্যাকশন আইডি জমা → যাচাই হলে চালু।
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  final _sender = TextEditingController();
  final _trx = TextEditingController();
  String? _planId;
  PayMethod _method = PayMethod.bkash;
  String? _senderErr;
  String? _trxErr;
  bool _busy = false;
  String? _msg;
  bool _msgError = false;

  @override
  void dispose() {
    _sender.dispose();
    _trx.dispose();
    super.dispose();
  }

  Future<void> _submit(List<SubscriptionPlan> plans) async {
    final plan = plans.where((p) => p.id == _planId).firstOrNull;
    final sender = normalizeCode(_sender.text);
    final trx = _trx.text.trim().toUpperCase().replaceAll(RegExp(r'\s'), '');
    setState(() {
      _senderErr = RegExp(r'^01[3-9][0-9]{8}$').hasMatch(sender)
          ? null
          : 'যে নম্বর থেকে টাকা পাঠিয়েছেন, ১১ অঙ্কের সেই নম্বর দিন';
      _trxErr = RegExp(r'^[A-Z0-9]{6,20}$').hasMatch(trx)
          ? null
          : 'ট্রানজ্যাকশন আইডি (TrxID) ৬-২০ অক্ষরের হবে, যেমন 8N7A6D5E';
      _msg = null;
    });
    if (plan == null) {
      setState(() {
        _msg = 'আগে একটি প্ল্যান বাছুন।';
        _msgError = true;
      });
      return;
    }
    if (_senderErr != null || _trxErr != null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('অনুরোধ পাঠাবেন?'),
        content: Text(
            '${plan.name} · ${formatTaka(plan.pricePaisa)}\n${_method.label} থেকে: ${toBanglaDigits(sender)}\nTrxID: $trx\n\n'
            'টাকা পাঠানোর পর আমরা মিলিয়ে দেখে সাবস্ক্রিপশন চালু করব।'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('হ্যাঁ, পাঠান')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await ref.read(subscriptionRepositoryProvider).submit(
          planId: plan.id, method: _method, senderNumber: sender, trxId: trx);
      _sender.clear();
      _trx.clear();
      if (mounted) {
        setState(() {
          _msg = 'অনুরোধ জমা হয়েছে। যাচাই হলে সাবস্ক্রিপশন চালু হবে।';
          _msgError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _msg = paymentErrorText(e);
          _msgError = true;
        });
      }
    } finally {
      ref.invalidate(myPaymentRequestsProvider);
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _numberRow(String label, String number) => Row(
        children: [
          Expanded(
              child: Text('$label: ${number.isEmpty ? 'এখনো দেওয়া হয়নি' : toBanglaDigits(number)}',
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          if (number.isNotEmpty)
            IconButton(
              tooltip: 'নম্বর কপি',
              icon: const Icon(Icons.copy, size: 20),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: number));
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('নম্বর কপি হয়েছে')));
                }
              },
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(subscriptionStatusProvider);
    final plans = ref.watch(subscriptionPlansProvider);
    final reqs = ref.watch(myPaymentRequestsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('সাবস্ক্রিপশন')),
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
              error: (_, __) => const Text('অবস্থা জানা যায়নি। ইন্টারনেট দেখে নিচে টেনে রিফ্রেশ করুন।',
                  style: TextStyle(color: AppColors.warning)),
              data: (s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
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
                  const SizedBox(height: 20),
                  const Text('১. প্ল্যান বাছুন',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  plans.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (_, __) => const Text('প্ল্যান আনা যায়নি।'),
                    data: (list) => Column(children: [
                      for (final p in list)
                        Card(
                          color: AppColors.card,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                                color: _planId == p.id ? AppColors.primary : Colors.transparent,
                                width: 2),
                          ),
                          child: ListTile(
                            onTap: () => setState(() => _planId = p.id),
                            leading: Icon(
                                _planId == p.id ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: AppColors.primary),
                            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: p.months > 1
                                ? Text('মাসে প্রায় ${formatTaka((p.pricePaisa / p.months).round())}')
                                : null,
                            trailing: Text(formatTaka(p.pricePaisa),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('২. টাকা পাঠান',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        color: AppColors.card,
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('বিকাশ বা নগদ অ্যাপ থেকে নিচের যেকোনো নম্বরে "Send Money" করুন:'),
                              _numberRow('বিকাশ', s.bkashNumber),
                              _numberRow('নগদ', s.nagadNumber),
                              if (s.note.isNotEmpty) Text(s.note),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('৩. টাকা পাঠানোর তথ্য দিন',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<PayMethod>(
                        segments: [
                          for (final m in PayMethod.values)
                            ButtonSegment(value: m, label: Text(m.label)),
                        ],
                        selected: {_method},
                        onSelectionChanged: (v) => setState(() => _method = v.first),
                      ),
                      const SizedBox(height: 12),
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
                      const SizedBox(height: 12),
                      if (_msg != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(_msg!,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _msgError ? AppColors.warning : AppColors.success)),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy || (s.bkashNumber.isEmpty && s.nagadNumber.isEmpty)
                              ? null
                              : () => _submit(list),
                          child: Text(_busy ? 'পাঠানো হচ্ছে...' : 'অনুরোধ পাঠান'),
                        ),
                      ),
                      if (s.bkashNumber.isEmpty && s.nagadNumber.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('পেমেন্টের নম্বর এখনো চালু হয়নি। সাপোর্টে জানান।',
                              style: TextStyle(color: AppColors.secondaryText)),
                        ),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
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
