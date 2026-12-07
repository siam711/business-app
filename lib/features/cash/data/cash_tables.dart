import 'package:drift/drift.dart';

/// নগদ টাকার খাতা। শুধু যোগ হয়; নগদ = এই লেনদেনগুলোর যোগফল।
/// বাকির অংশ এখানে আসে না। ভুল হলে উল্টো লেনদেন (reversal) যোগ হয়।
@DataClassName('CashEntryRow')
class CashEntries extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text()();
  TextColumn get kind => text()();
  IntColumn get deltaPaisa => integer()();
  TextColumn get refId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get category => text().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class CashKinds {
  static const sale = 'sale';
  static const saleCancel = 'sale_cancel';
  static const purchase = 'purchase';
  static const purchaseCancel = 'purchase_cancel';
  static const customerPayment = 'customer_payment';
  static const supplierPayment = 'supplier_payment';
  static const deposit = 'deposit';
  static const expense = 'expense';
  static const reversal = 'reversal';
}
