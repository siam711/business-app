import 'package:business_app/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('খোলার সংখ্যা জমা থাকে', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.recordLaunch(), 1);
    expect(await db.recordLaunch(), 2);
  });
}
