import 'party.dart';

abstract interface class PartyRepository {
  Stream<List<Party>> watchAll(PartyKind kind);

  Future<Party> add({
    required PartyKind kind,
    required String name,
    String? phone,
    String? address,
    required int openingBalancePaisa,
  });

  Future<void> update(
    String id, {
    required String name,
    String? phone,
    String? address,
  });

  /// কাস্টমার টাকা দিলে বা আমি সাপ্লায়ারকে টাকা দিলে বাকি কমে।
  /// বাকির চেয়ে বেশি লেখা যায় না।
  Future<void> recordPayment(String id,
      {required int amountPaisa, String? note});

  /// ভুল সংশোধনের জন্য; কারণ লিখতেই হয়।
  Future<void> adjust(String id,
      {required int deltaPaisa, required String reason});

  Future<void> archive(String id);

  Stream<List<PartyEntry>> watchEntries(String id);
}
