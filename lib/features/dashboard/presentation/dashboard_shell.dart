import 'package:flutter/material.dart';

import '../../business/domain/business.dart';
import 'dashboard_page.dart';
import 'more_page.dart';
import 'widgets/soon.dart';

/// নিচের চার মেনু: হোম, কাস্টমার, রিপোর্ট, আরও।
class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key, required this.business});
  final Business business;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardPage(business: widget.business),
          const ComingSoonPage(
            title: 'কাস্টমার',
            note: 'কাস্টমারের তালিকা ও হিসাব পরের ধাপে আসছে।',
          ),
          const ComingSoonPage(
            title: 'রিপোর্ট',
            note: 'দৈনিক, মাসিক ও বার্ষিক রিপোর্ট এবং PDF পরে আসছে।',
          ),
          MorePage(business: widget.business),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'হোম'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'কাস্টমার'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'রিপোর্ট'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'আরও'),
        ],
      ),
    );
  }
}
