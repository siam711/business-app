import '../../products/domain/product.dart';

/// একদিনের হিসাব। সব টাকা পয়সায়।
class DayReport {
  const DayReport({
    required this.day,
    this.salesPaisa = 0,
    this.salesCount = 0,
    this.grossProfitPaisa = 0,
    this.purchasesPaisa = 0,
    this.expensesPaisa = 0,
    this.depositsPaisa = 0,
  });

  final DateTime day;

  /// নিশ্চিত বিক্রির মোট (বাকি সহ, বাতিল বাদে)।
  final int salesPaisa;
  final int salesCount;

  /// বিক্রয়মূল্য − কেনা-দাম।
  final int grossProfitPaisa;

  /// নিশ্চিত কেনার মোট (বাতিল বাদে)।
  final int purchasesPaisa;
  final int expensesPaisa;
  final int depositsPaisa;

  /// লাভ = বিক্রি থেকে লাভ − খরচ (ড্যাশবোর্ডের "আজকের লাভ"-এর সঙ্গে একই নিয়ম)।
  int get netProfitPaisa => grossProfitPaisa - expensesPaisa;
}

class ReportTotals {
  const ReportTotals(this.days);
  final List<DayReport> days;

  int get sales => days.fold(0, (a, d) => a + d.salesPaisa);
  int get salesCount => days.fold(0, (a, d) => a + d.salesCount);
  int get purchases => days.fold(0, (a, d) => a + d.purchasesPaisa);
  int get expenses => days.fold(0, (a, d) => a + d.expensesPaisa);
  int get deposits => days.fold(0, (a, d) => a + d.depositsPaisa);
  int get netProfit => days.fold(0, (a, d) => a + d.netProfitPaisa);
}

/// একটি পণ্যের নির্দিষ্ট সময়ের বিক্রি ও বর্তমান স্টক।
class ProductStat {
  const ProductStat({
    required this.productId,
    required this.name,
    required this.unit,
    required this.soldQtyMilli,
    required this.soldPaisa,
    required this.stockMilli,
  });
  final String productId;
  final String name;
  final ProductUnit unit;
  final int soldQtyMilli;
  final int soldPaisa;
  final int stockMilli;
}

/// জনপ্রিয় = বেশি বিক্রি হওয়া (অন্তত কিছু বিক্রি হয়েছে এমন)।
List<ProductStat> popularProducts(List<ProductStat> all, {int limit = 10}) {
  final sold = all.where((s) => s.soldQtyMilli > 0).toList()
    ..sort((a, b) {
      final c = b.soldPaisa.compareTo(a.soldPaisa);
      return c != 0 ? c : a.name.compareTo(b.name);
    });
  return sold.take(limit).toList();
}

/// কম বিক্রি = স্টকে আছে অথচ কম (বা একদম) বিক্রি হয়েছে।
List<ProductStat> slowProducts(List<ProductStat> all, {int limit = 10}) {
  final inStock = all.where((s) => s.stockMilli > 0).toList()
    ..sort((a, b) {
      final c = a.soldPaisa.compareTo(b.soldPaisa);
      return c != 0 ? c : a.name.compareTo(b.name);
    });
  return inStock.take(limit).toList();
}
