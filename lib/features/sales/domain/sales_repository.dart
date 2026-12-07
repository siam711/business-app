import 'sale.dart';

abstract interface class SalesRepository {
  /// বিক্রি নিশ্চিত: স্টক কমে, পরিশোধিত টাকা নগদে যায়, বাকি কাস্টমারের পাওনায়।
  Future<Sale> confirmSale({
    String? partyId,
    required List<SaleLineInput> lines,
    required int paidPaisa,
    String? note,
  });

  /// বাতিল: স্টক ফেরে, নগদ ও পাওনা উল্টে যায়। কারণ আবশ্যক।
  Future<void> cancelSale(String id, {required String reason});

  Stream<List<Sale>> watchRecent({int? limit});
  Stream<Sale?> watchSale(String id);
  Stream<SalesToday> watchToday();
}
