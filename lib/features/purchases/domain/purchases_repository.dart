import 'purchase.dart';

abstract interface class PurchasesRepository {
  /// কেনা নিশ্চিত: স্টক বাড়ে, দেওয়া টাকা নগদ থেকে কমে, বাকি সাপ্লায়ারের দেনায়।
  /// পণ্যের কেনা-দাম সর্বশেষ কেনা-দামে আপডেট হয়।
  Future<Purchase> confirmPurchase({
    String? partyId,
    required List<PurchaseLineInput> lines,
    required int paidPaisa,
    String? note,
  });

  /// বাতিল: স্টক কমে, নগদ ফেরে, দেনা উল্টে যায়।
  /// কেনা মাল ইতিমধ্যে বিক্রি হয়ে গেলে বাতিল করা যায় না।
  Future<void> cancelPurchase(String id, {required String reason});

  Stream<List<Purchase>> watchRecent({int? limit});
  Stream<Purchase?> watchPurchase(String id);
}
