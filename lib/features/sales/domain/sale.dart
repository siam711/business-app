enum SaleStatus {
  confirmed('confirmed', 'নিশ্চিত'),
  cancelled('cancelled', 'বাতিল');

  const SaleStatus(this.code, this.label);
  final String code;
  final String label;

  static SaleStatus fromCode(String c) =>
      SaleStatus.values.firstWhere((s) => s.code == c);
}

/// পরিমাণ (হাজার ভাগে) × একক দাম (পয়সা) = লাইনের মোট, পয়সায়, কাছের পয়সায় গোল করে।
int saleLineTotal(int unitPricePaisa, int qtyMilli) =>
    (unitPricePaisa * qtyMilli + 500) ~/ 1000;

class SaleLineInput {
  const SaleLineInput({
    required this.productId,
    required this.qtyMilli,
    required this.unitPricePaisa,
  });
  final String productId;
  final int qtyMilli;
  final int unitPricePaisa;
}

class SaleItem {
  const SaleItem({
    required this.productId,
    required this.productName,
    required this.qtyMilli,
    required this.unitPricePaisa,
    required this.linePaisa,
    required this.lineCostPaisa,
  });
  final String productId;
  final String productName;
  final int qtyMilli;
  final int unitPricePaisa;
  final int linePaisa;

  /// বিক্রির সময়ের কেনা-দামে খরচ; পরে দাম বদলালেও এটা বদলায় না।
  final int lineCostPaisa;
}

class Sale {
  const Sale({
    required this.id,
    this.partyId,
    this.partyName,
    required this.totalPaisa,
    required this.paidPaisa,
    required this.status,
    this.note,
    required this.createdAt,
    this.cancelledAt,
    this.cancelReason,
    this.items = const [],
  });

  final String id;
  final String? partyId;
  final String? partyName;
  final int totalPaisa;
  final int paidPaisa;
  final SaleStatus status;
  final String? note;
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final List<SaleItem> items;

  int get duePaisa => totalPaisa - paidPaisa;
  bool get isCancelled => status == SaleStatus.cancelled;
}

class SalesToday {
  const SalesToday({
    required this.salesPaisa,
    required this.profitPaisa,
    required this.count,
  });
  static const zero = SalesToday(salesPaisa: 0, profitPaisa: 0, count: 0);

  /// আজকের নিশ্চিত বিক্রির মোট (বাকি সহ, বাতিল বাদে)।
  final int salesPaisa;

  /// বিক্রি থেকে লাভ = বিক্রয়মূল্য − কেনা-দাম। খরচ মডিউল এলে খরচ বাদ যাবে।
  final int profitPaisa;
  final int count;
}
