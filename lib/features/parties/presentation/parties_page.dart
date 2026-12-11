import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../application/party_providers.dart';
import '../domain/party.dart';
import 'party_avatar.dart';
import 'party_detail_screen.dart';
import 'party_form_screen.dart';

/// কাস্টমার ও সাপ্লায়ার: দুটি ট্যাব।
class PartiesPage extends StatelessWidget {
  const PartiesPage({super.key, this.initialKind = PartyKind.customer});
  final PartyKind initialKind;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialKind.index,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('কাস্টমার ও সাপ্লায়ার'),
            bottom: const TabBar(
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: [Tab(text: 'কাস্টমার'), Tab(text: 'সাপ্লায়ার')],
            ),
          ),
          body: TabBarView(
            children: [for (final k in PartyKind.values) PartyList(kind: k)],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: null,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('নতুন যোগ করুন'),
            onPressed: () {
              final kind = PartyKind.values[DefaultTabController.of(context).index];
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PartyFormScreen(kind: kind)));
            },
          ),
        ),
      ),
    );
  }
}

class PartyList extends ConsumerWidget {
  const PartyList({super.key, required this.kind, this.limit});
  final PartyKind kind;

  /// ড্যাশবোর্ডে সংক্ষিপ্ত তালিকার জন্য।
  final int? limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(partiesProvider(kind));
    return list.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (all) {
        if (all.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'এখনো কোনো ${kind.label} নেই।',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.secondaryText),
              ),
            ),
          );
        }
        final shown = limit == null ? all : all.take(limit!).toList();
        final children = [
          for (final p in shown)
            Card(
              color: AppColors.card,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: PartyAvatar(
                    name: p.name, photoPath: p.photoPath, radius: 22),
                title: Text(p.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: p.phone == null ? null : Text(toBanglaDigits(p.phone!)),
                trailing: p.balancePaisa == 0
                    ? const Text('বাকি নেই',
                        style: TextStyle(color: AppColors.secondaryText))
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(formatTaka(p.balancePaisa.abs()),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: p.balancePaisa < 0
                                      ? AppColors.text
                                      : kind == PartyKind.customer
                                          ? AppColors.success
                                          : AppColors.warning)),
                          Text(
                              p.balancePaisa < 0 ? 'অগ্রিম' : kind.balanceLabel,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.secondaryText)),
                        ],
                      ),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => PartyDetailScreen(partyId: p.id))),
              ),
            ),
        ];
        if (limit != null) {
          return Column(children: children);
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: children,
        );
      },
    );
  }
}
