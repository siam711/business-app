class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.months,
    required this.pricePaisa,
  });
  final String id;
  final String name;
  final int months;
  final int pricePaisa;
}

class SubscriptionStatus {
  const SubscriptionStatus({
    required this.expiresAt,
    required this.active,
    required this.enforced,
    required this.bkashNumber,
    required this.nagadNumber,
    required this.note,
  });
  final DateTime? expiresAt;
  final bool active;

  /// মালিক পেওয়াল চালু করেছেন কি না; বন্ধ থাকলে কিছু আটকায় না।
  final bool enforced;
  final String bkashNumber;
  final String nagadNumber;
  final String note;

  /// পেইড সুবিধা এখন ব্যবহার করা যাবে কি না।
  bool get canUsePaid => !enforced || active;
}

enum PayMethod {
  bkash('bkash', 'বিকাশ'),
  nagad('nagad', 'নগদ');

  const PayMethod(this.code, this.label);
  final String code;
  final String label;
}

enum PaymentStatus { pending, approved, rejected }

class PaymentRequest {
  const PaymentRequest({
    required this.id,
    required this.planName,
    required this.months,
    required this.amountPaisa,
    required this.method,
    required this.trxId,
    required this.status,
    required this.rejectReason,
    required this.createdAt,
  });
  final String id;
  final String planName;
  final int months;
  final int amountPaisa;
  final PayMethod method;
  final String trxId;
  final PaymentStatus status;
  final String? rejectReason;
  final DateTime createdAt;
}

abstract interface class SubscriptionRepository {
  Future<SubscriptionStatus> status();
  Future<List<SubscriptionPlan>> plans();
  Future<List<PaymentRequest>> myRequests();
  Future<void> submit({
    required String planId,
    required PayMethod method,
    required String senderNumber,
    required String trxId,
  });
}
