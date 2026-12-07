import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'widgets/recent_activity.dart';
import 'widgets/soon.dart';

/// রিপোর্ট ও PDF এখনো বানানো হয়নি; আপাতত সব লেনদেনের তালিকা।
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('রিপোর্ট')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Row(
              children: [
                SoonBadge(),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'দৈনিক, সাপ্তাহিক, মাসিক ও বার্ষিক রিপোর্ট এবং PDF পরে আসছে।',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Text('সাম্প্রতিক লেনদেন',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            RecentActivityList(),
          ],
        ),
      );
}
