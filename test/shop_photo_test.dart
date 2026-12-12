import 'dart:io';

import 'package:business_app/core/storage/local_cache.dart';
import 'package:business_app/features/business/application/shop_photo.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/dashboard/presentation/more_page.dart';
import 'package:business_app/features/parties/application/entry_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _biz = Business(
    id: 'b1', ownerName: 'আলী', name: 'আলীর দোকান', type: BusinessType.grocery);

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('sp');
    LocalCache.init(dir);
  });
  tearDown(() {
    LocalCache.reset();
    dir.deleteSync(recursive: true);
  });

  test('ছবির পথ ফোনে থাকে, সরালে মুছে যায়, ব্যবসা আলাদা', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(shopPhotoProvider('b1')), isNull);
    LocalCache.write('shopphoto_b1', '/x/a.jpg');
    final c2 = ProviderContainer();
    addTearDown(c2.dispose);
    expect(c2.read(shopPhotoProvider('b1')), '/x/a.jpg');
    expect(c2.read(shopPhotoProvider('b2')), isNull);
  });

  testWidgets('আরও পাতা থেকে ছবি বসানো ও সরানো', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    late WidgetRef r;
    await t.pumpWidget(ProviderScope(
      overrides: [
        entryPhotoPickerProvider.overrideWithValue((camera) async => '/none/shop.jpg'),
      ],
      child: MaterialApp(
        home: Consumer(builder: (c, ref, _) {
          r = ref;
          return const MorePage(business: _biz);
        }),
      ),
    ));
    expect(r.read(shopPhotoProvider('b1')), isNull);
    await t.tap(find.byKey(const Key('shopPhotoBtn')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('shopPhotoRemove')), findsNothing);
    await t.tap(find.byKey(const Key('shopPhotoGallery')));
    await t.pumpAndSettle();
    expect(r.read(shopPhotoProvider('b1')), '/none/shop.jpg');
    expect(LocalCache.read('shopphoto_b1'), '/none/shop.jpg');

    await t.tap(find.byKey(const Key('shopPhotoBtn')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('shopPhotoRemove')));
    await t.pumpAndSettle();
    expect(r.read(shopPhotoProvider('b1')), isNull);
    expect(LocalCache.read('shopphoto_b1'), isNull);
  });
}
