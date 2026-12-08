import 'package:flutter/material.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../domain/sale.dart';

/// বিক্রির রসিদ (ছবি আকারে শেয়ারের জন্য)। প্রস্থ ৩২০।
class ReceiptDocument extends StatelessWidget {
  const ReceiptDocument(
      {super.key, required this.businessName, required this.sale});
  static const width = 320.0;
  final String businessName;
  final Sale sale;

  Widget _kv(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k,
                style: TextStyle(
                    fontSize: bold ? 16 : 13,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
            Text(v,
                style: TextStyle(
                    fontSize: bold ? 18 : 13,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(businessName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
            const SizedBox(height: 2),
            const Text('বিক্রির রসিদ',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
            if (sale.isCancelled)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('— বাতিল —',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                        fontSize: 16)),
              ),
            const Divider(height: 20),
            Text(formatDateTimeBn(sale.createdAt),
                style: const TextStyle(fontSize: 12)),
            Text('ক্রেতা: ${sale.partyName ?? 'নগদ ক্রেতা'}',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            for (final i in sale.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.productName,
                              style: const TextStyle(fontSize: 14)),
                          Text(
                              '${formatQuantity(i.qtyMilli)} × ${formatTaka(i.unitPricePaisa)}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.secondaryText)),
                        ],
                      ),
                    ),
                    Text(formatTaka(i.linePaisa),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            const Divider(height: 20),
            _kv('মোট', formatTaka(sale.totalPaisa), bold: true),
            _kv('পরিশোধ', formatTaka(sale.paidPaisa)),
            _kv('বাকি', formatTaka(sale.duePaisa)),
            const Divider(height: 20),
            const Text('ধন্যবাদ, আবার আসবেন',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
            const SizedBox(height: 4),
            const Text('Khatazo',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: AppColors.secondaryText)),
          ],
        ),
      );
}
