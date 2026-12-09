class AdminPayment {
  const AdminPayment({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.planName,
    required this.months,
    required this.amountPaisa,
    required this.method,
    required this.senderNumber,
    required this.trxId,
    required this.status,
    required this.rejectReason,
    required this.createdAt,
  });
  final String id;
  final String? fullName;
  final String? phone;
  final String? email;
  final String planName;
  final int months;
  final int amountPaisa;
  final String method; // 'bkash' | 'nagad'
  final String senderNumber;
  final String trxId;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? rejectReason;
  final DateTime createdAt;
  bool get pending => status == 'pending';
  String get methodLabel => method == 'bkash' ? 'বিকাশ' : 'নগদ';
}

class AdminPlan {
  const AdminPlan({
    required this.id,
    required this.name,
    required this.months,
    required this.pricePaisa,
    required this.active,
    required this.sortOrder,
  });
  final String id;
  final String name;
  final int months;
  final int pricePaisa;
  final bool active;
  final int sortOrder;
}

abstract interface class AdminSubscriptionRepository {
  Future<List<AdminPayment>> payments();
  Future<void> decide(String id, {required bool approve, String? reason});
  Future<List<AdminPlan>> plans();
  Future<void> savePlan({
    String? id,
    required String name,
    required int months,
    required int pricePaisa,
    required bool active,
    required int sortOrder,
  });
  Future<Map<String, String>> settings();
  Future<void> setSetting(String key, String value);
  Future<void> grant(String userId, int months);
}
