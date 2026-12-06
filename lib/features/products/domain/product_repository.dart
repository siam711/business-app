import 'product.dart';

abstract interface class ProductRepository {
  /// তালিকা থেকে সরানো হয়নি এমন পণ্য, নাম অনুযায়ী।
  Stream<List<Product>> watchAll();

  Future<Product> add({
    required String name,
    required ProductUnit unit,
    required int salePricePaisa,
    required int costPricePaisa,
    required int openingStockMilli,
  });

  /// নাম ও দাম বদলায়। স্টক এখান থেকে বদলায় না।
  Future<void> update(
    String id, {
    required String name,
    required int salePricePaisa,
    required int costPricePaisa,
  });

  /// স্টক বাড়ায় (deltaMilli > 0) বা কমায় (< 0)। কারণ দিতেই হবে।
  Future<void> adjustStock(
    String productId, {
    required int deltaMilli,
    required String reason,
  });

  /// পণ্য মোছা হয় না, শুধু তালিকা থেকে সরানো হয়। হিসাব অক্ষত থাকে।
  Future<void> archive(String id);

  Stream<List<StockMovement>> watchMovements(String productId);
}
