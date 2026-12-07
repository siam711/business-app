enum PurchaseStatus {
  confirmed('confirmed', 'নিশ্চিত'),
  cancelled('cancelled', 'বাতিল');

  const PurchaseStatus(this.code, this.label);
  final String code;
  final String label;

  static PurchaseStatus fromCode(String c) =>
      PurchaseStatus.values.firstWhere((s) => s.code == c);
}

class PurchaseLineInput {
  const PurchaseLineInput({
    required this.productId,
    required this.qtyMilli,
    required this.unitCostPaisa,
  });
  final String productId;
  final int qtyMilli;
  final int unitCostPaisa;
}

class PurchaseItem {
  const PurchaseItem({
    required this.productId,
    required this.productName,
    required this.qtyMilli,
    required this.unitCostPaisa,
    required this.linePaisa,
  });
  final String productId;
  final String productName;
  final int qtyMilli;
  final int unitCostPaisa;
  final int linePaisa;
}

class Purchase {
  const Purchase({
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
  final PurchaseStatus status;
  final String? note;
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final List<PurchaseItem> items;

  /// সাপ্লায়ারকে যা এখনো দেওয়া হয়নি (আমার দেনা)।
  int get duePaisa => totalPaisa - paidPaisa;
  bool get isCancelled => status == PurchaseStatus.cancelled;
}
