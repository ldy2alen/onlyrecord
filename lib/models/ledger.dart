import 'package:drift/drift.dart';

class Ledgers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 20)();
  TextColumn get icon => text()();
  IntColumn get createdAt => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}
