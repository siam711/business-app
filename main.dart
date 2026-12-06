import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

void main() => runApp(const LekhaApp());

class AppColors {
  static const navy = Color(0xFF192A50);
  static const pink = Color(0xFFEFA7C4);
  static const pinkPale = Color(0xFFFFF0F6);
  static const background = Color(0xFFFFF9FC);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF20263A);
  static const muted = Color(0xFF858B9B);
  static const border = Color(0xFFF0EAF0);
  static const green = Color(0xFF25866B);
  static const red = Color(0xFFC65C70);
  static const lavender = Color(0xFFF0EFFA);
}

class LekhaApp extends StatelessWidget {
  const LekhaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        secondary: AppColors.pink,
        surface: AppColors.surface,
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LEKHA',
      theme: base.copyWith(
        textTheme: GoogleFonts.hindSiliguriTextTheme(base.textTheme).apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.navy,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.navy,
          elevation: 0,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedNav = 0;
  int selectedPeopleTab = 0;
  String search = '';

  final customers = const [
    Person(name: 'রহিম উদ্দিন', subtitle: 'Customer · 017XXXXXXXX', amount: '৳ ২,০০০', isDue: true),
    Person(name: 'করিম স্টোর', subtitle: 'Customer · 018XXXXXXXX', amount: '৳ ১,২৫০', isDue: true),
    Person(name: 'ABC মোবাইল', subtitle: 'Supplier · Wholesale', amount: '৳ ৮,৫০০', isDue: false),
    Person(name: 'নিউ টেলিকম', subtitle: 'Supplier · 019XXXXXXXX', amount: '৳ ৩,২০০', isDue: false),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = customers.where((p) {
      final q = search.trim().toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.subtitle.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _shopHeader(),
                    const SizedBox(height: 18),
                    _noticeBanner(),
                    const SizedBox(height: 24),
                    _sectionTitle('ড্যাশবোর্ড', 'Dashboard'),
                    const SizedBox(height: 12),
                    _featureGrid(),
                    const SizedBox(height: 22),
                    _balanceCards(),
                    const SizedBox(height: 22),
                    _searchField(),
                    const SizedBox(height: 18),
                    _peopleSection(filtered),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _shopHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.pinkPale,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.storefront_rounded, color: AppColors.navy, size: 25),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mobile Point', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy)),
              Text('আমার ব্যবসা  ·  My Business', style: TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _showMessage('বিজ্ঞপ্তি'),
          icon: const Icon(Icons.notifications_none_rounded, color: AppColors.navy, size: 26),
          style: IconButton.styleFrom(backgroundColor: Colors.white),
        ),
        IconButton(
          onPressed: () => _showMessage('প্রোফাইল'),
          icon: const Icon(Icons.more_horiz_rounded, color: AppColors.navy),
          style: IconButton.styleFrom(backgroundColor: Colors.white),
        ),
      ],
    );
  }

  Widget _noticeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, Color(0xFF2D416F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.pink.withOpacity(.20), borderRadius: BorderRadius.circular(20)),
                  child: const Text('LEKHA UPDATE', style: TextStyle(color: AppColors.pink, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: .8)),
                ),
                const SizedBox(height: 10),
                const Text('আপনার ব্যবসার হিসাব\nথাকুক আরও সহজ', style: TextStyle(color: Colors.white, fontSize: 19, height: 1.35, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                const Text('প্রতিদিনের লেনদেন গুছিয়ে রাখুন', style: TextStyle(color: Color(0xFFDCE2F0), fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(color: AppColors.pink.withOpacity(.17), borderRadius: BorderRadius.circular(19)),
            child: const Icon(Icons.auto_graph_rounded, color: AppColors.pink, size: 35),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.navy)),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(subtitle, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
        ),
      ],
    );
  }

  Widget _featureGrid() {
    final features = [
      Feature('স্টক', 'Stock', Icons.inventory_2_outlined, AppColors.pinkPale),
      Feature('ক্যাশ বক্স', 'Cash Box', Icons.account_balance_wallet_outlined, AppColors.lavender),
      Feature('ক্যালকুলেটর', 'Calculator', Icons.calculate_outlined, const Color(0xFFFFF4E5)),
      Feature('তাগাদা পাঠাই', 'Send Reminder', Icons.notifications_active_outlined, const Color(0xFFEAF5F2)),
      Feature('জনপ্রিয় পণ্য', 'Popular Products', Icons.trending_up_rounded, const Color(0xFFFFF0F6)),
      Feature('কম বিক্রি', 'Low Selling', Icons.trending_down_rounded, const Color(0xFFF1F2F8)),
      Feature('ব্যবসার পরিকল্পনা', 'Business Plan', Icons.event_note_outlined, const Color(0xFFEAF2FB)),
    ];

    return GridView.builder(
      itemCount: features.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.9,
      ),
      itemBuilder: (context, index) {
        final f = features[index];
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showMessage('${f.bn} ফিচারটি পরবর্তী ধাপে তৈরি হবে'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(color: f.tint, borderRadius: BorderRadius.circular(13)),
                    child: Icon(f.icon, color: AppColors.navy, size: 21),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.bn, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.navy)),
                        const SizedBox(height: 2),
                        Text(f.en, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _balanceCards() {
    return Row(
      children: [
        Expanded(
          child: _balanceCard(
            title: 'আমার দেনা',
            subtitle: 'আমি টাকা দেব',
            amount: '৳ ১২,৫০০',
            color: AppColors.pinkPale,
            amountColor: AppColors.navy,
            icon: Icons.call_made_rounded,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _balanceCard(
            title: 'আমার পাওনা',
            subtitle: 'আমি টাকা পাব',
            amount: '৳ ২৫,৪৫০',
            color: AppColors.navy,
            amountColor: Colors.white,
            icon: Icons.call_received_rounded,
            dark: true,
          ),
        ),
      ],
    );
  }

  Widget _balanceCard({
    required String title,
    required String subtitle,
    required String amount,
    required Color color,
    required Color amountColor,
    required IconData icon,
    bool dark = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: TextStyle(color: dark ? AppColors.pink : AppColors.navy, fontSize: 12, fontWeight: FontWeight.w700))),
              Icon(icon, color: dark ? AppColors.pink : AppColors.navy, size: 17),
            ],
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(amount, style: TextStyle(color: amountColor, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.5)),
          ),
          const SizedBox(height: 3),
          Text(subtitle, style: TextStyle(color: dark ? const Color(0xFFD9DFF0) : const Color(0xFF6E5261), fontSize: 10)),
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      onChanged: (value) => setState(() => search = value),
      style: const TextStyle(fontSize: 13, color: AppColors.text),
      decoration: InputDecoration(
        hintText: 'কাস্টমার বা সাপ্লায়ার খুঁজুন...',
        hintStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.muted),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: AppColors.pink, width: 1.5)),
      ),
    );
  }

  Widget _peopleSection(List<Person> filtered) {
    final visible = filtered.where((p) => selectedPeopleTab == 0 ? p.subtitle.startsWith('Customer') : p.subtitle.startsWith('Supplier')).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: Text('কাস্টমার ও সাপ্লায়ার', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy))),
            TextButton(onPressed: () => _showMessage('সব তালিকা'), child: const Text('সব দেখুন', style: TextStyle(color: AppColors.navy, fontSize: 11))),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: const Color(0xFFF1EDF2), borderRadius: BorderRadius.circular(13)),
          child: Row(
            children: [
              _personTab('কাস্টমার', 0),
              _personTab('সাপ্লায়ার', 1),
            ],
          ),
        ),
        const SizedBox(height: 9),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: Text('কোনো তথ্য পাওয়া যায়নি', style: TextStyle(color: AppColors.muted))),
          )
        else
          ...visible.map(_personTile),
      ],
    );
  }

  Widget _personTab(String label, int index) {
    final active = selectedPeopleTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedPeopleTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active ? [BoxShadow(color: AppColors.navy.withOpacity(.06), blurRadius: 7, offset: const Offset(0, 2))] : [],
          ),
          child: Center(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? AppColors.navy : AppColors.muted))),
        ),
      ),
    );
  }

  Widget _personTile(Person person) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: person.isDue ? AppColors.pinkPale : AppColors.lavender,
            child: Icon(person.isDue ? Icons.person_outline_rounded : Icons.storefront_outlined, color: AppColors.navy, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
                Text(person.subtitle, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
              ],
            ),
          ),
          Text(person.amount, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: person.isDue ? AppColors.red : AppColors.navy)),
        ],
      ),
    );
  }

  Widget _bottomNavigation() {
    const items = [
      (Icons.home_rounded, 'হোম'),
      (Icons.people_alt_outlined, 'People'),
      (Icons.add_rounded, 'নতুন'),
      (Icons.bar_chart_rounded, 'রিপোর্ট'),
      (Icons.menu_rounded, 'আরও'),
    ];

    return NavigationBar(
      height: 68,
      backgroundColor: Colors.white,
      indicatorColor: AppColors.pinkPale,
      selectedIndex: selectedNav,
      onDestinationSelected: (i) {
        setState(() => selectedNav = i);
        if (i != 0) _showMessage('${items[i].$2} বিভাগটি পরবর্তী ধাপে তৈরি হবে');
      },
      destinations: [
        for (var i = 0; i < items.length; i++)
          NavigationDestination(
            icon: Icon(items[i].$1, color: AppColors.muted),
            selectedIcon: Icon(items[i].$1, color: AppColors.navy),
            label: items[i].$2,
          ),
      ],
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
      ),
    );
  }
}

class Feature {
  final String bn;
  final String en;
  final IconData icon;
  final Color tint;
  const Feature(this.bn, this.en, this.icon, this.tint);
}

class Person {
  final String name;
  final String subtitle;
  final String amount;
  final bool isDue;
  const Person({required this.name, required this.subtitle, required this.amount, required this.isDue});
}
