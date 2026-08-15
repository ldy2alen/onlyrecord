import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

import 'connection/native.dart' if (dart.library.html) 'connection/web.dart'
    as connection;

import '../models/category.dart';
import '../models/ledger.dart';
import '../models/record.dart';
import '../models/budget.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Categories, Ledgers, Records, Budgets])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(connection.openConnection());

  /// 测试专用：使用外部提供的执行器（如内存数据库）构造实例。
  @visibleForTesting
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedData();
    },
    onUpgrade: (m, from, to) async {
      if (from < 3) {
        await _seedData();
      }
    },
    beforeOpen: (details) async {
      if (details.wasCreated || details.hadUpgrade) return;
      // Ensure seed data exists even if migration didn't run
      final count = await (select(categories)..limit(1)).get();
      if (count.isEmpty) {
        await _seedData();
      }
    },
  );

  Future<void> _seedData() async {
    // 预置支出分类
    final expenseCategories = [
      {'name': '餐饮', 'icon': 'restaurant', 'color': '#FF9800', 'type': 'expense'},
      {'name': '交通', 'icon': 'directions_car', 'color': '#2196F3', 'type': 'expense'},
      {'name': '购物', 'icon': 'shopping_cart', 'color': '#E91E63', 'type': 'expense'},
      {'name': '娱乐', 'icon': 'sports_esports', 'color': '#9C27B0', 'type': 'expense'},
      {'name': '住房', 'icon': 'home', 'color': '#795548', 'type': 'expense'},
      {'name': '医疗', 'icon': 'local_hospital', 'color': '#F44336', 'type': 'expense'},
      {'name': '教育', 'icon': 'school', 'color': '#3F51B5', 'type': 'expense'},
      {'name': '其他', 'icon': 'more_horiz', 'color': '#9E9E9E', 'type': 'expense'},
    ];

    // 预置收入分类
    final incomeCategories = [
      {'name': '工资', 'icon': 'account_balance', 'color': '#4CAF50', 'type': 'income'},
      {'name': '奖金', 'icon': 'emoji_events', 'color': '#FFC107', 'type': 'income'},
      {'name': '兼职', 'icon': 'work', 'color': '#00BCD4', 'type': 'income'},
      {'name': '理财', 'icon': 'trending_up', 'color': '#8BC34A', 'type': 'income'},
      {'name': '红包', 'icon': 'redeem', 'color': '#F44336', 'type': 'income'},
      {'name': '其他', 'icon': 'more_horiz', 'color': '#9E9E9E', 'type': 'income'},
    ];

    for (final cat in [...expenseCategories, ...incomeCategories]) {
      await into(categories).insert(
        CategoriesCompanion.insert(
          name: cat['name']!,
          icon: cat['icon']!,
          color: cat['color']!,
          type: cat['type']!,
        ),
      );
    }

    // 预置默认账本
    await into(ledgers).insert(
      LedgersCompanion.insert(
        name: '日常账本',
        icon: 'book',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        isDefault: const Value(true),
      ),
    );
  }

  // 记录相关查询
  Future<List<ExpenseRecord>> getRecordsByMonth(int ledgerId, int year, int month) {
    final start = DateTime(year, month).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1).millisecondsSinceEpoch;
    return (select(records)
          ..where((r) => r.ledgerId.equals(ledgerId))
          ..where((r) => r.date.isBiggerOrEqualValue(start))
          ..where((r) => r.date.isSmallerThanValue(end))
          ..orderBy([(r) => OrderingTerm.desc(r.date)]))
        .get();
  }

  Future<int> insertRecord(RecordsCompanion entry) {
    return into(records).insert(entry);
  }

  Future<bool> updateRecord(RecordsCompanion entry) {
    return update(records).replace(entry);
  }

  Future<bool> deleteRecord(int id) async {
    final count = await (delete(records)..where((r) => r.id.equals(id))).go();
    return count > 0;
  }

  // 分类查询
  Future<List<Category>> getCategoriesByType(String type) {
    return (select(categories)..where((c) => c.type.equals(type))).get();
  }

  Future<int> insertCategory(CategoriesCompanion entry) {
    return into(categories).insert(entry);
  }

  Future<bool> deleteCategory(int id) async {
    final count = await (delete(categories)..where((c) => c.id.equals(id))).go();
    return count > 0;
  }

  // 账本查询
  Future<List<Ledger>> getAllLedgers() => select(ledgers).get();

  Future<Ledger?> getDefaultLedger() {
    return (select(ledgers)..where((l) => l.isDefault.equals(true)))
        .getSingleOrNull();
  }

  Future<int> insertLedger(LedgersCompanion entry) {
    return into(ledgers).insert(entry);
  }

  Future<bool> updateLedger(LedgersCompanion entry) {
    return update(ledgers).replace(entry);
  }

  Future<int> deleteLedgerById(int id) {
    return (delete(ledgers)..where((l) => l.id.equals(id))).go();
  }

  // 预算查询
  Future<List<Budget>> getBudgetsByMonth(int ledgerId, String month) {
    return (select(budgets)
          ..where((b) => b.ledgerId.equals(ledgerId))
          ..where((b) => b.month.equals(month)))
        .get();
  }

  Future<int> upsertBudget(BudgetsCompanion entry) {
    return into(budgets).insertOnConflictUpdate(entry);
  }

  // 统计查询
  Future<double> getMonthlyTotal(int ledgerId, int year, int month, String type) {
    final start = DateTime(year, month).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1).millisecondsSinceEpoch;
    final amountSum = records.amount.sum();
    final query = selectOnly(records)
      ..addColumns([amountSum])
      ..where(records.ledgerId.equals(ledgerId))
      ..where(records.type.equals(type))
      ..where(records.date.isBiggerOrEqualValue(start))
      ..where(records.date.isSmallerThanValue(end));
    return query.map((row) => row.read(amountSum) ?? 0.0).getSingle();
  }

  Future<Map<int, double>> getCategoryTotals(int ledgerId, int year, int month, String type) async {
    final start = DateTime(year, month).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1).millisecondsSinceEpoch;
    final amountSum = records.amount.sum();
    final query = selectOnly(records)
      ..addColumns([records.categoryId, amountSum])
      ..where(records.ledgerId.equals(ledgerId))
      ..where(records.type.equals(type))
      ..where(records.date.isBiggerOrEqualValue(start))
      ..where(records.date.isSmallerThanValue(end))
      ..groupBy([records.categoryId]);
    final rows = await query.get();
    return {
      for (final row in rows) row.read(records.categoryId)!: row.read(amountSum) ?? 0.0,
    };
  }

  Future<Map<int, double>> getDailyTotals(int ledgerId, int year, int month, String type) async {
    final start = DateTime(year, month).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1).millisecondsSinceEpoch;
    // 读取当月原始记录后按「本地日」在 Dart 侧聚合，返回键与前端
    // DateTime(year, month, day).millisecondsSinceEpoch（本地零点）一致，
    // 避免按 UTC 日分组导致时区键错位。月度数据量小，内存聚合开销可忽略。
    final query = selectOnly(records)
      ..addColumns([records.date, records.amount])
      ..where(records.ledgerId.equals(ledgerId))
      ..where(records.type.equals(type))
      ..where(records.date.isBiggerOrEqualValue(start))
      ..where(records.date.isSmallerThanValue(end));
    final rows = await query.get();
    final totals = <int, double>{};
    for (final row in rows) {
      final date = DateTime.fromMillisecondsSinceEpoch(row.read(records.date)!);
      final day = DateTime(date.year, date.month, date.day);
      final amount = row.read(records.amount) ?? 0.0;
      totals.update(day.millisecondsSinceEpoch, (v) => v + amount,
          ifAbsent: () => amount);
    }
    return totals;
  }
}
