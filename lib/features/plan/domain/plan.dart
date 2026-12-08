/// মাসিক লক্ষ্য। null মানে লক্ষ্য ঠিক করা নেই।
class Plan {
  const Plan({this.salesTargetPaisa, this.profitTargetPaisa});
  final int? salesTargetPaisa;
  final int? profitTargetPaisa;
}

abstract interface class PlanRepository {
  Future<Plan> load();
  Future<void> save(Plan plan);
}

/// লক্ষ্য পূরণে আজ থেকে মাস শেষ (আজ সহ) প্রতিদিন গড়ে কত লাগবে; পূরণ হয়ে গেলে ০।
int perDayNeeded({
  required int targetPaisa,
  required int achievedPaisa,
  required int daysLeftIncludingToday,
}) {
  final remaining = targetPaisa - achievedPaisa;
  if (remaining <= 0 || daysLeftIncludingToday <= 0) return 0;
  return (remaining + daysLeftIncludingToday - 1) ~/ daysLeftIncludingToday;
}
