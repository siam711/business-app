import 'package:drift/drift.dart';

/// নগদ টাকার খাতা। শুধু যোগ হয়; নগদ = এই লেনদেনগুলোর যোগফল।
/// বাকিতে বিক্রির বাকি অংশ এখানে আসে না।
@DataClassName('CashEntryRow')
class CashEntries extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get kind => text()();
  IntColumn get deltaPaisa => integer()();
  TextColumn get refId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class CashKinds {
  static const sale = 'sale';
  static const saleCancel = 'sale_cancel';
  static const customerPayment = 'customer_payment';
  static const supplierPayment = 'supplier_payment';
}
