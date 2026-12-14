import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money_format.dart';
import '../../../core/theme/app_colors.dart';
import '../application/product_providers.dart';
import '../domain/product.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('পণ্য ও স্টক')),
      body: products.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'এখনো কোনো পণ্য নেই।\nনিচের বাটনে চেপে প্রথম পণ্য যোগ করুন।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: list.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              if (i == 0) return _StockValueCard(list);
              final p = list[i - 1];
              final empty = p.stockMilli <= 0;
              return Card(
                color: AppColors.card,
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('বিক্রয় মূল্য ${formatTaka(p.salePricePaisa)}'),
                  trailing: Text(
                    '${formatQuantity(p.stockMilli)} ${p.unit.label}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: empty ? AppColors.warning : AppColors.success,
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ProductDetailScreen(productId: p.id),
                  )),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('পণ্য যোগ করুন'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProductFormScreen()),
        ),
      ),
    );
  }
}

class _StockValueCard extends StatelessWidget {
  const _StockValueCard(this.list);
  final List<Product> list;

  @override
  Widget build(BuildContext context) {
    final cost = stockValuePaisa(list, byCost: true);
    final sale = stockValuePaisa(list, byCost: false);
    final inStock = list.where((p) => p.stockMilli > 0).length;
    return Container(
      key: const Key('stockValueCard'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, Color(0xFFF0508F)]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('মোট স্টকের দাম (কেনা দামে)',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 4),
        Text(formatTaka(cost),
            key: const Key('stockCostValue'),
            style: const TextStyle(
                color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Text('বিক্রয় দামে: ${formatTaka(sale)}',
                key: const Key('stockSaleValue'),
                style: const TextStyle(color: Colors.white, fontSize: 13.5)),
          ),
          Text('স্টকে আছে ${toBanglaDigits('$inStock')}টি পণ্য',
              style: const TextStyle(color: Colors.white, fontSize: 13.5)),
        ]),
      ]),
    );
  }
}
