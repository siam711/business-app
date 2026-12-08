import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../reports/presentation/month_year_views.dart';
import '../../reports/presentation/period_report_view.dart';
import '../../reports/presentation/product_ranking_screen.dart';
import 'widgets/recent_activity.dart';

/// রিপোর্ট: আজ, ৭ দিন, মাস, বছর ও সব লেনদেন। মাস ও বছরের রিপোর্ট PDF/ছবি করা যায়।
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 5,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('রিপোর্ট'),
            bottom: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: [
                Tab(text: 'আজ'),
                Tab(text: '৭ দিন'),
                Tab(text: 'মাস'),
                Tab(text: 'বছর'),
                Tab(text: 'লেনদেন'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              const PeriodReportView(days: 1),
              const PeriodReportView(days: 7),
              const MonthReportView(),
              const YearReportView(),
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      for (final e in [
                        ('জনপ্রিয় পণ্য', true),
                        ('কম বিক্রি পণ্য', false),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => ProductRankingScreen(
                                          popular: e.$2))),
                              child: Text(e.$1),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const SizedBox(height: 16),
                  const RecentActivityList(),
                ],
              ),
            ],
          ),
        ),
      );
}
