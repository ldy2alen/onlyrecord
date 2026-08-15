import 'package:drift/drift.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 20)();
  TextColumn get icon => text()();
  TextColumn get color => text()();
  TextColumn get type => text()(); // "income" or "expense"
}
