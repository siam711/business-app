import 'package:flutter/material.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../domain/party.dart';

/// কাস্টমার/সাপ্লায়ারের হিসাবের বিবরণ (PDF/ছবির জন্য)। প্রস্থ ৫৯৫।
class PartyStatementDocument extends StatelessWidget {
  const PartyStatementDocument({
    super.key,
    required this.businessName,
    required this.party,
    required this.entries,
  });

  static const width = 595.0;
  final String businessName;
  final Party party;

  /// যেকোনো ক্রমে দিলে হয়; এখানে পুরোনো থেকে নতুন সাজানো হয়।
  final List<PartyEntry> entries;

  Widget _cell(String t,
          {bool head = false, TextAlign align = TextAlign.right, int flex = 2}) =>
      Expanded(
        flex: flex,
        child: Text(t,
            textAlign: align,
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: head ? FontWeight.w700 : FontWeight.w400)),
      );

  @override
  Widget build(BuildContext context) {
    final isCustomer = party.kind == PartyKind.customer;
    final sorted = [...entries]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    var credit = 0;
    var paid = 0;
    var running = 0;
    final rows = <Widget>[];
    for (final e in sorted) {
      if (e.deltaPaisa > 0) {
        credit += e.deltaPaisa;
      } else {
        paid += -e.deltaPaisa;
      }
      running += e.deltaPaisa;
      final label = e.kind.labelFor(party.kind);
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _cell(formatDateTimeBn(e.createdAt).split(' ').first,
              align: TextAlign.left, flex: 2),
          _cell(e.note == null ? label : '$label\n${e.note}',
              align: TextAlign.left, flex: 4),
          _cell(e.deltaPaisa > 0 ? formatTaka(e.deltaPaisa) : ''),
          _cell(e.deltaPaisa < 0 ? formatTaka(-e.deltaPaisa) : ''),
          _cell(formatTaka(running)),
        ]),
      ));
      rows.add(const Divider(height: 1));
    }
    final dueLabel = isCustomer ? 'আমার পাওনা' : 'আমার দেনা';
    final paidLabel = isCustomer ? 'মোট জমা পেয়েছি' : 'মোট পরিশোধ করেছি';

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(businessName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('হিসাবের বিবরণ: ${party.name}',
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
                if (party.phone != null && party.phone!.isNotEmpty)
                  Text('মোবাইল: ${toBanglaDigits(party.phone!)}',
                      style: const TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final e in [
                ('মোট বাকি যোগ', credit),
                (paidLabel, paid),
                (dueLabel, party.balancePaisa),
              ])
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                    decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(formatTaka(e.$2),
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w700))),
                        const SizedBox(height: 2),
                        Text(e.$1, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(children: [
            _cell('তারিখ', head: true, align: TextAlign.left, flex: 2),
            _cell('বিবরণ', head: true, align: TextAlign.left, flex: 4),
            _cell('বাকি যোগ', head: true),
            _cell(isCustomer ? 'জমা' : 'পরিশোধ', head: true),
            _cell('ব্যালেন্স', head: true),
          ]),
          const Divider(),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('কোনো লেনদেন নেই।'),
            ),
          ...rows,
          const SizedBox(height: 14),
          Text('তৈরি: ${formatDateTimeBn(DateTime.now())} · Khatazo',
              style: const TextStyle(fontSize: 10, color: Color(0xFF6B6B6B))),
        ],
      ),
    );
  }
}
