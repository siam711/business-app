import 'package:business_app/features/business/domain/business.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('৯টি ধরন, সব বাংলা লেবেল ও আলাদা কোড', () {
    expect(BusinessType.values.length, 9);
    expect(BusinessType.values.map((t) => t.code).toSet().length, 9);
    for (final t in BusinessType.values) {
      expect(RegExp(r'[ঀ-৿]').hasMatch(t.label), isTrue);
    }
  });

  test('ডেটাবেজের কোড থেকে ধরন', () {
    expect(BusinessType.fromCode('pharmacy'), BusinessType.pharmacy);
    expect(BusinessType.fromCode('unknown'), BusinessType.other);
  });
}
