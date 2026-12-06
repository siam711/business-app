enum BusinessType {
  grocery('grocery', 'মুদি দোকান'),
  mobileShop('mobile_shop', 'মোবাইল দোকান'),
  clothing('clothing', 'কাপড়ের দোকান'),
  pharmacy('pharmacy', 'ফার্মেসি'),
  restaurant('restaurant', 'রেস্টুরেন্ট'),
  wholesale('wholesale', 'পাইকারি ব্যবসা'),
  retail('retail', 'খুচরা ব্যবসা'),
  service('service', 'সার্ভিস ব্যবসা'),
  other('other', 'অন্যান্য');

  const BusinessType(this.code, this.label);

  /// ডেটাবেজে যে মান সংরক্ষিত হয়। একবার দিলে বদলানো যাবে না।
  final String code;
  final String label;

  static BusinessType fromCode(String code) => BusinessType.values.firstWhere(
        (t) => t.code == code,
        orElse: () => BusinessType.other,
      );
}

class Business {
  const Business({
    required this.id,
    required this.ownerName,
    required this.name,
    required this.type,
    this.address,
  });

  final String id;
  final String ownerName;
  final String name;
  final String? address;
  final BusinessType type;
}
