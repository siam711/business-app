import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/money/money_format.dart';
import '../../reminders/application/reminder_providers.dart';
import '../application/support_providers.dart';
import '../domain/support_faq.dart';
import 'support_history_screen.dart';

class _Msg {
  const _Msg(this.text, {required this.mine});
  final String text;
  final bool mine;
}

/// সাপোর্ট: সাধারণ প্রশ্নে চাপলে উত্তর, না মিললে লিখে পাঠান; আগের বার্তা "হিস্ট্রি"তে।
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[];
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
        }
      });

  void _ask(Faq f) {
    setState(() {
      _error = null;
      _msgs
        ..add(_Msg(f.question, mine: true))
        ..add(_Msg(f.answer, mine: false));
    });
    _toEnd();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(supportRepositoryProvider).send(text);
      _ctrl.clear();
      ref.invalidate(mySupportRequestsProvider);
      if (mounted) {
        setState(() => _msgs
          ..add(_Msg(text, mine: true))
          ..add(const _Msg(
              'বার্তা পাঠানো হয়েছে। সাপোর্টের উত্তর এলে ওপরের "হিস্ট্রি"তে দেখতে পাবেন।',
              mine: false)));
        _toEnd();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'পাঠানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _helpline() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _HelplineSheet(),
      );

  Widget _bubble(_Msg m) => Align(
        alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: m.mine ? AppColors.primary : const Color(0xFFF1F1F4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!m.mine)
                const Text('Khatazo সাপোর্ট',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
              Text(m.text,
                  style: TextStyle(
                      fontSize: 14.5, color: m.mine ? Colors.white : Colors.black87)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final canSend = _ctrl.text.trim().isNotEmpty && !_sending;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('সাপোর্ট'),
        actions: [
          TextButton.icon(
            key: const Key('helplineBtn'),
            onPressed: _helpline,
            icon: const Icon(Icons.headset_mic_outlined, color: Colors.white, size: 20),
            label: const Text('হেল্পলাইন', style: TextStyle(color: Colors.white)),
          ),
          TextButton.icon(
            key: const Key('historyBtn'),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SupportHistoryScreen())),
            icon: const Icon(Icons.history, color: Colors.white, size: 20),
            label: const Text('হিস্ট্রি', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                if (_msgs.isEmpty) ...[
                  const SizedBox(height: 12),
                  const Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: AppColors.primary,
                      child: Icon(Icons.forum_rounded, color: Colors.white, size: 38),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: Text('স্বাগতম আপনাকে',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                        'কীভাবে সাহায্য করতে পারি? নিজের প্রশ্ন বেছে নিন অথবা নিজে লিখুন।',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.secondaryText)),
                  ),
                  const SizedBox(height: 18),
                ],
                for (final m in _msgs) _bubble(m),
                if (_msgs.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('আরও প্রশ্ন:',
                        style: TextStyle(color: AppColors.secondaryText)),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: _msgs.isEmpty ? WrapAlignment.center : WrapAlignment.start,
                  children: [
                    for (var i = 0; i < supportFaqs.length; i++)
                      ActionChip(
                        key: Key('faq_$i'),
                        label: Text(supportFaqs[i].question),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFD9D9D9)),
                        onPressed: () => _ask(supportFaqs[i]),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(_error!, style: const TextStyle(color: AppColors.warning)),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('supportInput'),
                      controller: _ctrl,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'আপনি কি জানতে চান এখানে লিখুন',
                        filled: true,
                        fillColor: AppColors.primarySoft,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: AppColors.primary, width: 2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: IconButton.filled(
                      key: const Key('sendBtn'),
                      tooltip: 'পাঠান',
                      onPressed: canSend ? _send : null,
                      icon: _sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(52, 52),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HelplineSheet extends ConsumerWidget {
  const _HelplineSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(helplineNumberProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('হেল্পলাইন',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          phone.when(
            loading: () => const Padding(
                padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
            error: (_, __) => const Text('নম্বর আনা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।',
                textAlign: TextAlign.center),
            data: (p) => p.isEmpty
                ? const Text(
                    'হেল্পলাইন নম্বর এখনো চালু হয়নি। নিচের ঘরে লিখে বার্তা পাঠান, উত্তর "হিস্ট্রি"তে পাবেন।',
                    textAlign: TextAlign.center)
                : Column(children: [
                    Text(toBanglaDigits(p),
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        key: const Key('callHelpline'),
                        onPressed: () => ref
                            .read(urlOpenerProvider)(Uri(scheme: 'tel', path: p)),
                        icon: const Icon(Icons.call),
                        label: const Text('কল করুন'),
                      ),
                    ),
                  ]),
          ),
          const SizedBox(height: 12),
          const Text('ইমেইল: mdsiam7182@gmail.com',
              style: TextStyle(color: AppColors.secondaryText)),
        ]),
      ),
    );
  }
}
