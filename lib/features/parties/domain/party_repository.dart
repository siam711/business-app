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
  /// [at] না দিলে এখনকার সময়; ভবিষ্যতের তারিখ দেওয়া যায় না।
  Future<void> recordPayment(String id,
      {required int amountPaisa,
      String? note,
      DateTime? at});

  /// বাকি বাড়ে: কাস্টমারকে বাকিতে দিলাম, বা সাপ্লায়ারের কাছ থেকে বাকিতে নিলাম।
  /// নগদের হিসাব বদলায় না।
  Future<void> recordCredit(String id,
      {required int amountPaisa,
      String? note,
      DateTime? at});

  /// ভুল সংশোধনের জন্য; কারণ লিখতেই হয়।
  Future<void> adjust(String id,
      {required int deltaPaisa, required String reason});

  /// প্রোফাইল ছবি বসায়; null দিলে সরায়।
  Future<void> setPhoto(String id, String? path);

  Future<void> archive(String id);

  Stream<List<PartyEntry>> watchEntries(String id);
}
