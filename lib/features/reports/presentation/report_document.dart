import 'package:flutter/material.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../domain/report.dart';

const banglaMonths = [
  'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
  'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
];

class ReportRowData {
  const ReportRowData(this.label, this.totals);
  final String label;
  final ReportTotals totals;
}

/// PDF/ছবির জন্য রিপোর্টের নথি। প্রস্থ ৫৯৫ (A4-এর অনুপাতে)।
class ReportDocument extends StatelessWidget {
  const ReportDocument({
    super.key,
    required this.businessName,
    required this.title,
    required this.rowsHeader,
    required this.totals,
    required this.rows,
  });

  static const width = 595.0;
  final String businessName;
  final String title;
  final String rowsHeader;
  final ReportTotals totals;
  final List<ReportRowData> rows;

  Widget _cell(String t,
          {bool head = false, TextAlign align = TextAlign.right, int flex = 2}) =>
      Expanded(
        flex: flex,
        child: Text(t,
            textAlign: align,
            style: TextStyle(
                fontSize: 12,
                fontWeight: head ? FontWeight.w700 : FontWeight.w400)),
      );

  Widget _line(String label, int sales, int purchases, int expenses, int profit,
          {bool head = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            _cell(label, head: head, align: TextAlign.left, flex: 3),
            _cell(head ? 'বিক্রি' : formatTaka(sales), head: head),
            _cell(head ? 'কেনা' : formatTaka(purchases), head: head),
            _cell(head ? 'খরচ' : formatTaka(expenses), head: head),
            _cell(head ? 'লাভ' : formatTaka(profit), head: head),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final active = rows.where((r) {
      final t = r.totals;
      return t.sales != 0 || t.purchases != 0 || t.expenses != 0 || t.deposits != 0;
    }).toList();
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
                Text(title,
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final e in [
                ('মোট বিক্রি', totals.sales),
                ('মোট লাভ', totals.netProfit),
                ('মোট কেনা', totals.purchases),
                ('মোট খরচ', totals.expenses),
              ])
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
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
          const SizedBox(height: 4),
          Text('টাকা জমা ${formatTaka(totals.deposits)} · '
              '${toBanglaDigits('${totals.salesCount}')}টি বিক্রি',
              style: const TextStyle(fontSize: 11, color: AppColors.secondaryText)),
          const SizedBox(height: 16),
          _line(rowsHeader, 0, 0, 0, 0, head: true),
          const Divider(height: 1),
          if (active.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('এই সময়ে কোনো লেনদেন নেই'),
            )
          else
            for (final r in active)
              _line(r.label, r.totals.sales, r.totals.purchases,
                  r.totals.expenses, r.totals.netProfit),
          const Divider(height: 16),
          _line('মোট', totals.sales, totals.purchases, totals.expenses,
              totals.netProfit),
          const SizedBox(height: 16),
          const Text(
            'লাভ = বিক্রয়মূল্য − কেনা-দাম − খরচ। বাকিতে বিক্রি বিক্রির মোটে ধরা, নগদে নয়। '
            'লেনদেন নেই এমন দিন/মাস বাদ দেওয়া হয়েছে।',
            style: TextStyle(fontSize: 10, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 4),
          Text('Khatazo থেকে তৈরি · ${formatDateTimeBn(DateTime.now())}',
              style: const TextStyle(fontSize: 10, color: AppColors.secondaryText)),
        ],
      ),
    );
  }
}
