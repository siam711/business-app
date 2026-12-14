enum ProductUnit {
  piece('piece', 'পিস'),
  kg('kg', 'কেজি'),
  gram('gram', 'গ্রাম'),
  litre('litre', 'লিটার'),
  dozen('dozen', 'ডজন'),
  packet('packet', 'প্যাকেট');

  const ProductUnit(this.code, this.label);

  /// ডেটাবেজে যে মান সংরক্ষিত হয়; একবার দিলে বদলানো যাবে না।
  final String code;
  final String label;

  static ProductUnit fromCode(String code) => ProductUnit.values.firstWhere(
        (u) => u.code == code,
        orElse: () => ProductUnit.piece,
      );
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.salePricePaisa,
    required this.costPricePaisa,
    required this.stockMilli,
  });

  final String id;
  final String name;
  final ProductUnit unit;
  final int salePricePaisa;
  final int costPricePaisa;

  /// বর্তমান স্টক, হাজার ভাগের এককে। লেনদেনের যোগফল থেকে হিসাব হয়।
  final int stockMilli;
}

enum StockMovementKind {
  opening('opening', 'শুরুর স্টক'),
  adjustment('adjustment', 'স্টক সমন্বয়'),
  sale('sale', 'বিক্রি'),
  saleCancel('sale_cancel', 'বিক্রি বাতিল'),
  purchase('purchase', 'কেনা'),
  purchaseCancel('purchase_cancel', 'কেনা বাতিল');

  const StockMovementKind(this.code, this.label);
  final String code;
  final String label;

  static StockMovementKind fromCode(String code) =>
      StockMovementKind.values.firstWhere(
        (k) => k.code == code,
        orElse: () => StockMovementKind.adjustment,
      );
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.kind,
    required this.deltaMilli,
    required this.createdAt,
    this.reason,
  });

  final String id;
  final StockMovementKind kind;
  final int deltaMilli;
  final String? reason;
  final DateTime createdAt;
}

/// মোট স্টকের দাম (পয়সায়)। শুধু যে পণ্যের স্টক আছে সেগুলো ধরা হয়; স্টক মাইনাস হলে ০।
/// [byCost] true হলে কেনা দামে, নইলে বিক্রয় দামে।
int stockValuePaisa(Iterable<Product> list, {required bool byCost}) {
  var total = 0;
  for (final p in list) {
    if (p.stockMilli <= 0) continue;
    final price = byCost ? p.costPricePaisa : p.salePricePaisa;
    total += (p.stockMilli * price + 500) ~/ 1000;
  }
  return total;
}
