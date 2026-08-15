import 'package:drift/drift.dart';
import 'category.dart';
import 'ledger.dart';

class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  IntColumn get ledgerId => integer().references(Ledgers, #id)();
  RealColumn get amount => real()();
  TextColumn get month => text()(); // "YYYY-MM"
}
