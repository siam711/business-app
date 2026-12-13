import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'amol_data.dart';
import 'amol_providers.dart';

/// ব্যবসায়ীর জন্য আমল ও দোয়া। ইন্টারনেট ছাড়াই চলে।
class AmolScreen extends ConsumerWidget {
  const AmolScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(amolSectionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবসায় বরকতের আমল')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
            child: const Text(
              'সব রিযিক আল্লাহর হাতে। হালাল পথে চেষ্টা করুন, সত্য বলুন, আর নিয়মিত দোয়া করুন। '
              'নিচের প্রতিটির সাথে সূত্রের নাম দেওয়া আছে। বিস্তারিত জানতে নির্ভরযোগ্য আলেমের কাছ থেকে যাচাই করে নিন।',
              style: TextStyle(fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 16),
          for (final s in sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
              child: Text(s.$1,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ),
            for (final a in s.$2) _AmolCard(a),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _AmolCard extends StatelessWidget {
  const _AmolCard(this.a);
  final Amol a;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.title,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
          if (a.arabic != null) ...[
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: double.infinity,
                child: Text(a.arabic!,
                    key: const Key('arabic'),
                    style: const TextStyle(fontSize: 22, height: 1.9)),
              ),
            ),
          ],
          if (a.bangla != null) ...[
            const SizedBox(height: 8),
            Text('উচ্চারণ: ${a.bangla}',
                key: const Key('bangla'),
                style: const TextStyle(
                    fontSize: 14.5, height: 1.6, color: AppColors.primary)),
          ],
          const SizedBox(height: 8),
          Text(a.meaning, style: const TextStyle(fontSize: 14, height: 1.5)),
          if (a.when != null) ...[
            const SizedBox(height: 6),
            Text('কখন: ${a.when}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
          ],
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: Text('সূত্র: ${a.source}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
            ),
            if (a.arabic != null)
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(
                      text: '${a.arabic!}\n${a.bangla ?? ''}'.trim()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('কপি'),
              ),
          ]),
        ]),
      ),
    );
  }
}
