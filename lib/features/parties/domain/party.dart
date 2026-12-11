enum PartyKind {
  customer('customer', 'কাস্টমার', 'পাওনা'),
  supplier('supplier', 'সাপ্লায়ার', 'দেনা');

  const PartyKind(this.code, this.label, this.balanceLabel);
  final String code;
  final String label;

  /// কাস্টমারের বাকি আমার "পাওনা", সাপ্লায়ারের বাকি আমার "দেনা"।
  final String balanceLabel;

  static PartyKind fromCode(String c) =>
      PartyKind.values.firstWhere((k) => k.code == c);
}

enum PartyEntryKind {
  opening('opening', 'শুরুর বাকি'),
  payment('payment', 'টাকা লেনদেন'),
  credit('credit', 'বাকি যোগ'),
  adjustment('adjustment', 'সমন্বয়'),
  sale('sale', 'বাকিতে বিক্রি'),
  saleCancel('sale_cancel', 'বিক্রি বাতিল'),
  purchase('purchase', 'বাকিতে কেনা'),
  purchaseCancel('purchase_cancel', 'কেনা বাতিল');

  const PartyEntryKind(this.code, this.label);
  final String code;
  final String label;

  static PartyEntryKind fromCode(String c) =>
      PartyEntryKind.values.firstWhere((k) => k.code == c);
}

class Party {
  const Party({
    required this.id,
    required this.kind,
    required this.name,
    this.phone,
    this.address,
    required this.balancePaisa,
    this.lastActivityAt,
    this.photoPath,
  });

  final String id;
  final PartyKind kind;
  final String name;
  final String? phone;
  final String? address;

  /// ধনাত্মক = বাকি আছে (কাস্টমার দেবে / আমি সাপ্লায়ারকে দেব)।
  /// ঋণাত্মক = অগ্রিম জমা।
  final int balancePaisa;

  /// সর্বশেষ লেনদেনের সময়; লেনদেন না থাকলে খোলার সময়।
  final DateTime? lastActivityAt;

  /// প্রোফাইল ছবি; ফোনে রাখা ফাইল (ক্লাউড ব্যাকআপে ছবি যায় না)।
  final String? photoPath;
}

class PartyEntry {
  const PartyEntry({
    required this.id,
    required this.kind,
    required this.deltaPaisa,
    this.note,
    required this.createdAt,
  });

  final String id;
  final PartyEntryKind kind;

  /// ধনাত্মক = বাকি বাড়ল, ঋণাত্মক = বাকি কমল।
  final int deltaPaisa;
  final String? note;
  final DateTime createdAt;
}

extension PartyEntryLabel on PartyEntryKind {
  /// কাস্টমার ও সাপ্লায়ারের জন্য আলাদা ভাষা।
  String labelFor(PartyKind party) {
    final customer = party == PartyKind.customer;
    switch (this) {
      case PartyEntryKind.credit:
        return customer ? 'বাকিতে দিলাম' : 'বাকিতে নিলাম';
      case PartyEntryKind.payment:
        return customer ? 'টাকা পেলাম' : 'টাকা দিলাম';
      default:
        return label;
    }
  }
}
