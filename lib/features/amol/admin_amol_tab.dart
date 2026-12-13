import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'amol_data.dart';
import 'amol_providers.dart';
import 'amol_repository.dart';

final adminAmolsProvider = FutureProvider.autoDispose<List<Amol>>(
    (ref) => ref.watch(amolRepositoryProvider).adminList());

/// অ্যাডমিন: নতুন আমল যোগ, বদল, বন্ধ/চালু, মোছা, আর কোন দিনে হোমে দেখাবে ঠিক করা।
class AdminAmolTab extends ConsumerWidget {
  const AdminAmolTab({super.key});

  void _snack(BuildContext c, String m) {
    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _run(BuildContext c, WidgetRef ref, Future<void> Function(AmolRepository) job) async {
    try {
      await job(ref.read(amolRepositoryProvider));
      ref.invalidate(adminAmolsProvider);
      ref.invalidate(remoteAmolsProvider);
    } catch (_) {
      _snack(c, 'কাজটি করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।');
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Amol? old) async {
    final title = TextEditingController(text: old?.title);
    final arabic = TextEditingController(text: old?.arabic);
    final bangla = TextEditingController(text: old?.bangla);
    final meaning = TextEditingController(text: old?.meaning);
    final source = TextEditingController(text: old?.source);
    final when = TextEditingController(text: old?.when);
    var section = amolSectionNames.contains(old?.section) ? old!.section : amolSectionNames.first;
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(old == null ? 'নতুন আমল' : 'আমল বদলান'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                key: const Key('amolSection'),
                value: section,
                decoration: const InputDecoration(labelText: 'ভাগ'),
                items: [
                  for (final s in amolSectionNames) DropdownMenuItem(value: s, child: Text(s))
                ],
                onChanged: (v) => setS(() => section = v ?? section),
              ),
              TextField(
                  key: const Key('amolTitle'),
                  controller: title,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'শিরোনাম *')),
              TextField(
                  key: const Key('amolArabic'),
                  controller: arabic,
                  maxLines: 3,
                  textDirection: TextDirection.rtl,
                  decoration: const InputDecoration(labelText: 'আরবি (ঐচ্ছিক)')),
              TextField(
                  key: const Key('amolBangla'),
                  controller: bangla,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'বাংলা উচ্চারণ (আরবি দিলে দিন)')),
              TextField(
                  key: const Key('amolMeaning'),
                  controller: meaning,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'বাংলা অর্থ/শিক্ষা *')),
              TextField(
                  key: const Key('amolSource'),
                  controller: source,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'সূত্র (যেমন: বুখারি) *')),
              TextField(
                  key: const Key('amolWhen'),
                  controller: when,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'কখন পড়বেন (ঐচ্ছিক)')),
              if (err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(err!, style: const TextStyle(color: AppColors.warning)),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
            FilledButton(
              key: const Key('amolSave'),
              onPressed: () {
                if (title.text.trim().isEmpty ||
                    meaning.text.trim().isEmpty ||
                    source.text.trim().isEmpty) {
                  setS(() => err = 'শিরোনাম, অর্থ ও সূত্র লিখতেই হবে');
                  return;
                }
                if (arabic.text.trim().isNotEmpty && bangla.text.trim().isEmpty) {
                  setS(() => err = 'আরবি দিলে বাংলা উচ্চারণও দিন');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('সংরক্ষণ'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final a = Amol(
      id: old?.id,
      section: section,
      title: title.text.trim(),
      arabic: arabic.text.trim().isEmpty ? null : arabic.text.trim(),
      bangla: bangla.text.trim().isEmpty ? null : bangla.text.trim(),
      meaning: meaning.text.trim(),
      source: source.text.trim(),
      when: when.text.trim().isEmpty ? null : when.text.trim(),
    );
    await _run(context, ref, (r) => r.save(a));
  }

  Future<void> _pickDate(BuildContext context, WidgetRef ref, Amol a) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'কোন দিনে হোমে দেখাবে?',
    );
    if (d == null || !context.mounted) return;
    await _run(context, ref, (r) => r.setDate(a.id!, amolDateKey(d)));
    _snack(context, 'ঠিক হয়েছে: ${amolDateKey(d)}');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Amol a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('আমল মুছবেন?'),
        content: const Text('সব গ্রাহকের অ্যাপ থেকে সরে যাবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('হ্যাঁ, মুছুন')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, ref, (r) => r.delete(a.id!));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(adminAmolsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('amolAdd'),
        onPressed: () => _edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('নতুন আমল'),
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: TextButton(
              onPressed: () => ref.invalidate(adminAmolsProvider),
              child: const Text('লোড করা যায়নি। আবার চেষ্টা করুন')),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            const Text(
                'এখানে যোগ করা আমল সবার অ্যাপে আসবে। "আজকের জন্য" চাপলে বেছে নেওয়া দিনে হোমে এটাই দেখাবে; '
                'কোনো দিনে কিছু ঠিক না করলে অ্যাপ নিজে থেকে ঘুরিয়ে দেখায়।',
                style: TextStyle(color: AppColors.secondaryText)),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('এখনো নিজের যোগ করা আমল নেই')),
              ),
            for (final a in items)
              Card(
                color: AppColors.card,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text(a.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      Switch(
                          value: a.active,
                          onChanged: (v) => _run(context, ref, (r) => r.setActive(a.id!, v))),
                    ]),
                    Text('${a.section} · সূত্র: ${a.source}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
                    if (a.showOn != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('হোমে দেখাবে: ${a.showOn}',
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary)),
                      ),
                    Wrap(children: [
                      TextButton.icon(
                        onPressed: () => _pickDate(context, ref, a),
                        icon: const Icon(Icons.event_available_outlined, size: 18),
                        label: const Text('আজকের জন্য'),
                      ),
                      if (a.showOn != null)
                        TextButton(
                            onPressed: () => _run(context, ref, (r) => r.setDate(a.id!, null)),
                            child: const Text('তারিখ সরান')),
                      IconButton(
                          tooltip: 'বদলান',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _edit(context, ref, a)),
                      IconButton(
                          tooltip: 'মুছুন',
                          icon: const Icon(Icons.delete_outline, color: AppColors.warning),
                          onPressed: () => _delete(context, ref, a)),
                    ]),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
