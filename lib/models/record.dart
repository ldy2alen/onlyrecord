import 'package:drift/drift.dart';
import 'category.dart';
import 'ledger.dart';

@DataClassName('ExpenseRecord')
class Records extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get amount => real()();
  TextColumn get type => text()(); // "income" or "expense"
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get ledgerId => integer().references(Ledgers, #id)();
  TextColumn get note => text().nullable()();
  IntColumn get date => integer()();
  IntColumn get createdAt => integer()();
}
