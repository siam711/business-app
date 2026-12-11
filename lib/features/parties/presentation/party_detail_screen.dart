import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../core/share/document_preview_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../business/application/business_providers.dart';
import '../../reminders/application/reminder_providers.dart';
import '../../reminders/domain/reminder_message.dart';
import '../../reminders/domain/txn_sms.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../reports/presentation/report_document.dart' show banglaMonths;
import '../application/entry_photo.dart';
import '../application/party_providers.dart';
import '../domain/party.dart';
import 'party_amount_dialog.dart';
import 'party_form_screen.dart';
import 'party_statement_document.dart';

/// কাস্টমার/সাপ্লায়ারের পাতা: উপরে বাকি, তাগাদা ও রিপোর্ট; মাঝে নতুন লেনদেনের ফর্ম; নিচে ইতিহাস।
class PartyDetailScreen extends ConsumerStatefulWidget {
  const PartyDetailScreen({super.key, required this.partyId});
  final String partyId;

  @override
  ConsumerState<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends ConsumerState<PartyDetailScreen> {
  final _give = TextEditingController();
  final _get = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  String? _photo;
  late bool _sms;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _sms = ref.read(smsPromptEnabledProvider);
  }

  @override
  void dispose() {
    _give.dispose();
    _get.dispose();
    _note.dispose();
    super.dispose();
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  int get _giveP => parseTakaToPaisa(_give.text) ?? 0;
  int get _getP => parseTakaToPaisa(_get.text) ?? 0;

  /// ঠিক একটি ঘরে সঠিক অঙ্ক থাকলেই নিশ্চিত করা যায়।
  bool get _valid => (_giveP > 0) != (_getP > 0);

  String _dateText(DateTime d) {
    final t = '${toBanglaDigits('${d.day}')} ${banglaMonths[d.month - 1]}';
    return d.year == DateTime.now().year ? t : '$t ${toBanglaDigits('${d.year}')}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _photoSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('ক্যামেরা'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('গ্যালারি'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          if (_photo != null)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('ছবি সরান'),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
        ]),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'remove') {
      setState(() => _photo = null);
      return;
    }
    try {
      final path = await ref.read(entryPhotoPickerProvider)(choice == 'camera');
      if (path != null && mounted) setState(() => _photo = path);
    } catch (_) {
      _toast('ছবি নেওয়া যায়নি। অনুমতি দেওয়া আছে কি না দেখুন।');
    }
  }

  void _showPhoto(String path) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: InteractiveViewer(
              child: Image.file(
                File(path),
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('ছবিটি এই ফোনে পাওয়া যায়নি।'),
                ),
              ),
            ),
          ),
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('বন্ধ করুন')),
        ]),
      ),
    );
  }

  Widget _thumb(String path, double size) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(path),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: size,
            height: size,
            color: const Color(0xFFEDEDED),
            child: const Icon(Icons.image_not_supported_outlined, size: 20),
          ),
        ),
      );

  Future<void> _submit(Party p) async {
    if (!_valid || _busy) return;
    final isGive = _giveP > 0;
    final amount = isGive ? _giveP : _getP;
    final kind = isGive ? PartyEntryKind.credit : PartyEntryKind.payment;
    final isCustomer = p.kind == PartyKind.customer;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('সংরক্ষণ করবেন?'),
        content: Text(
            '${p.name}\n${kind.labelFor(p.kind)}: ${formatTaka(amount)}\nতারিখ: ${_dateText(_date)}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('হ্যাঁ, সংরক্ষণ করুন')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final repo = ref.read(partyRepositoryProvider);
    final opener = ref.read(urlOpenerProvider);
    final biz = ref.read(myBusinessProvider).valueOrNull?.name ?? 'আমাদের দোকান';
    final phone = normalizeBdPhone(p.phone);
    final sendSms = isCustomer && phone != null && _sms;
    final note = _note.text;
    final photo = _photo;
    final date = _date;

    setState(() => _busy = true);
    try {
      if (isGive) {
        await repo.recordCredit(p.id,
            amountPaisa: amount, note: note, at: date, photoPath: photo);
      } else {
        await repo.recordPayment(p.id,
            amountPaisa: amount, note: note, at: date, photoPath: photo);
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _busy = false);
      _toast(e.message);
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _give.clear();
      _get.clear();
      _note.clear();
      _photo = null;
      _date = DateTime.now();
    });
    FocusScope.of(context).unfocus();
    _toast('সংরক্ষণ হয়েছে');
    if (sendSms) {
      final after = p.balancePaisa + (isGive ? amount : -amount);
      final msg = isGive
          ? creditSms(
              name: p.name,
              business: biz,
              amountPaisa: amount,
              balanceAfterPaisa: after)
          : paymentSms(
              name: p.name,
              business: biz,
              amountPaisa: amount,
              balanceAfterPaisa: after);
      final opened = await opener(smsUri('+$phone', msg));
      if (!opened) _toast('SMS অ্যাপ খোলা যায়নি।');
    }
  }

  Future<void> _adjust(Party p) async {
    final r = await askPartyAmount(
      context,
      title: 'সমন্বয়',
      hint: 'ভুল সংশোধনের জন্য। পুরোনো লেনদেন মোছা হয় না, নতুন সমন্বয় যোগ হয়।',
      textLabel: 'কারণ (আবশ্যক)',
      textRequired: true,
      askDirection: true,
    );
    if (r == null || !mounted) return;
    try {
      await ref.read(partyRepositoryProvider).adjust(p.id,
          deltaPaisa: r.increase ? r.paisa : -r.paisa, reason: r.text);
      _toast('সমন্বয় সংরক্ষণ হয়েছে');
    } on AppException catch (e) {
      _toast(e.message);
    }
  }

  Future<void> _archive(Party p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('তালিকা থেকে সরাবেন?'),
        content: Text('${p.name} তালিকা থেকে সরে যাবে। পুরোনো হিসাব থাকবে।'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('হ্যাঁ, সরান')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(partyRepositoryProvider).archive(p.id);
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      _toast(e.message);
    }
  }

  void _report(Party p, List<PartyEntry> entries) {
    final biz = ref.read(myBusinessProvider).valueOrNull?.name ?? 'আমাদের দোকান';
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DocumentPreviewScreen(
        title: 'হিসাবের বিবরণ',
        docWidth: PartyStatementDocument.width,
        fileBase: 'khatazo_statement',
        allowPdf: true,
        document: PartyStatementDocument(
            businessName: biz, party: p, entries: entries),
      ),
    ));
  }

  void _reminder(Party p) {
    final biz = ref.read(myBusinessProvider).valueOrNull?.name ?? 'আমাদের দোকান';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ReminderSheet(party: p, businessName: biz),
    );
  }

  String _ago(DateTime? last) {
    if (last == null) return '';
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(last.year, last.month, last.day))
        .inDays;
    return days <= 0 ? '(আজ)' : '(${toBanglaDigits('$days')} দিন আগে)';
  }

  Widget _chip({
    Key? key,
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    Color? color,
  }) =>
      Material(
        color: const Color(0xFFF1F1F4),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 20, color: color ?? AppColors.text),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(fontSize: 13, color: color ?? AppColors.text)),
            ]),
          ),
        ),
      );

  Widget _amountField(Key key, TextEditingController c, String hint,
          TextEditingController other) =>
      Expanded(
        child: TextField(
          key: key,
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]'))],
          onChanged: (v) {
            if (v.isNotEmpty) other.clear();
            setState(() {});
          },
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Padding(
              padding: EdgeInsets.all(14),
              child: Text('৳',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    ref.watch(myBusinessProvider); // রিপোর্ট/তাগাদায় দোকানের নাম লাগে
    final p = ref.watch(partyProvider(widget.partyId));
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final entries = ref.watch(partyEntriesProvider(widget.partyId)).valueOrNull ?? [];
    final isCustomer = p.kind == PartyKind.customer;
    final owed = p.balancePaisa > 0;
    final color = p.balancePaisa == 0
        ? AppColors.text
        : (isCustomer ? AppColors.success : AppColors.warning);
    final hasPhone = p.phone != null && p.phone!.isNotEmpty;
    final canSms = isCustomer && normalizeBdPhone(p.phone) != null;
    final initials = p.name.trim().isEmpty
        ? '?'
        : p.name.trim().split(RegExp(r'\s+')).take(2).map((w) => w.characters.first).join();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white,
            child: Text(initials,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17)),
                if (hasPhone)
                  GestureDetector(
                    key: const Key('phoneRow'),
                    onTap: () => ref
                        .read(urlOpenerProvider)(Uri(scheme: 'tel', path: p.phone)),
                    child: Row(children: [
                      const Icon(Icons.call, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(toBanglaDigits(p.phone!),
                          style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
              ],
            ),
          ),
        ]),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'edit') {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => PartyFormScreen(kind: p.kind, party: p)));
              } else if (v == 'adjust') {
                _adjust(p);
              } else if (v == 'archive') {
                _archive(p);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('তথ্য বদলান')),
              PopupMenuItem(value: 'adjust', child: Text('সমন্বয়')),
              PopupMenuItem(value: 'archive', child: Text('তালিকা থেকে সরান')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              key: const Key('confirmEntry'),
              onPressed: _valid && !_busy ? () => _submit(p) : null,
              child: const Text('নিশ্চিত', style: TextStyle(fontSize: 17)),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                      Text(
                          owed
                              ? (isCustomer ? 'পাবো ' : 'দেবো ')
                              : p.balancePaisa < 0
                                  ? 'অগ্রিম জমা '
                                  : 'কোনো বাকি নেই',
                          style: const TextStyle(
                              fontSize: 14, color: AppColors.secondaryText)),
                      if (p.balancePaisa != 0)
                        Text(formatTaka(p.balancePaisa.abs()),
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: color)),
                    ]),
                    Text(_ago(entries.isEmpty ? null : entries.first.createdAt),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.secondaryText)),
                  ],
                ),
              ),
              if (isCustomer)
                _chip(
                  key: const Key('reminderChip'),
                  icon: Icons.notifications_none,
                  label: 'তাগাদা',
                  onTap: owed
                      ? () => _reminder(p)
                      : () => _toast('এই কাস্টমারের কাছে কোনো বাকি নেই।'),
                ),
              const SizedBox(width: 8),
              _chip(
                key: const Key('reportChip'),
                icon: Icons.description_outlined,
                label: 'রিপোর্ট',
                onTap: () => _report(p, entries),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(children: [
            _amountField(const Key('giveField'), _give,
                isCustomer ? 'দিলাম/বেচা' : 'নিলাম/কিনলাম', _get),
            const SizedBox(width: 12),
            _amountField(const Key('getField'), _get,
                isCustomer ? 'পেলাম' : 'দিলাম', _give),
          ]),
          const SizedBox(height: 12),
          TextField(
            key: const Key('noteField'),
            controller: _note,
            decoration: InputDecoration(
              hintText: 'বিবরণ',
              prefixIcon: const Icon(Icons.edit_note, color: AppColors.text),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip(
                key: const Key('dateChip'),
                icon: Icons.calendar_month_outlined,
                label: _dateText(_date),
                onTap: _pickDate,
              ),
              if (isCustomer)
                Container(
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F1F4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('SMS পাঠান', style: TextStyle(fontSize: 13)),
                    Switch(
                      key: const Key('smsSwitch'),
                      value: canSms && _sms,
                      onChanged: canSms
                          ? (v) => setState(() => _sms = v)
                          : (_) => _toast(
                              'SMS পাঠাতে কাস্টমারের সঠিক মোবাইল নম্বর লাগবে।'),
                    ),
                  ]),
                ),
              _chip(
                key: const Key('photoChip'),
                icon: _photo == null
                    ? Icons.add_a_photo_outlined
                    : Icons.check_circle,
                label: _photo == null ? 'ছবি' : 'ছবি যোগ হয়েছে',
                color: _photo == null ? null : AppColors.success,
                onTap: _photoSheet,
              ),
            ],
          ),
          if (_photo != null) ...[
            const SizedBox(height: 12),
            Row(children: [
              GestureDetector(
                key: const Key('photoPreview'),
                onTap: () => _showPhoto(_photo!),
                child: _thumb(_photo!, 84),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'ছবি সরান',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _photo = null),
              ),
            ]),
          ],
          const SizedBox(height: 24),
          const Text('লেনদেনের ইতিহাস',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const Text('এখনো কোনো লেনদেন নেই।',
                style: TextStyle(color: AppColors.secondaryText)),
          for (final e in entries)
            Card(
              color: AppColors.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(e.kind.labelFor(p.kind)),
                subtitle: Text([
                  formatDateTimeBn(e.createdAt),
                  if (e.note != null) e.note!,
                ].join('\n')),
                isThreeLine: e.note != null,
                leading: e.photoPath == null
                    ? null
                    : GestureDetector(
                        key: Key('entryPhoto_${e.id}'),
                        onTap: () => _showPhoto(e.photoPath!),
                        child: _thumb(e.photoPath!, 48),
                      ),
                trailing: Text(
                  '${e.deltaPaisa > 0 ? '+' : '-'}${formatTaka(e.deltaPaisa.abs())}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: e.deltaPaisa > 0
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
