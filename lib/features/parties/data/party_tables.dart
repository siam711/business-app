import 'package:drift/drift.dart';

@DataClassName('PartyRow')
class Parties extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get kind => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// শুধু যোগ হয়; বাকি = এই লেনদেনগুলোর যোগফল।
@DataClassName('PartyEntryRow')
class PartyEntries extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get partyId => text().references(Parties, #id)();
  TextColumn get kind => text()();
  IntColumn get deltaPaisa => integer()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get photoPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
