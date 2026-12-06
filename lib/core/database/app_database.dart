import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [AppMeta])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'business_app'));

  /// টেবিল বদলালে সংখ্যা বাড়াতে হবে এবং onUpgrade-এ ধাপ যোগ করতে হবে।
  @override
  int get schemaVersion => 1;

  /// অ্যাপ কতবার খোলা হয়েছে তা এক বাড়িয়ে ফেরত দেয়।
  Future<int> recordLaunch() => transaction(() async {
        final row = await (select(appMeta)
              ..where((t) => t.key.equals('launch_count')))
            .getSingleOrNull();
        final next = (int.tryParse(row?.value ?? '') ?? 0) + 1;
        await into(appMeta).insertOnConflictUpdate(
          AppMetaCompanion.insert(key: 'launch_count', value: '$next'),
        );
        return next;
      });
}
