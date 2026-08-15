import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';

/// 向数据库插入一条记录，categoryId 缺省时按收支类型取预置分类。
Future<void> insertRecord(
  AppDatabase db,
  int ledgerId, {
  required double amount,
  required String type,
  required DateTime date,
  int? categoryId,
  String? note,
}) {
  return db.insertRecord(
    RecordsCompanion.insert(
      amount: amount,
      type: type,
      categoryId: categoryId ?? (type == 'income' ? 9 : 1),
      ledgerId: ledgerId,
      note: Value(note),
      date: date.millisecondsSinceEpoch,
      createdAt: date.millisecondsSinceEpoch,
    ),
  );
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('种子数据', () {
    test('预置 8 个支出分类和 6 个收入分类', () async {
      final categories = await db.select(db.categories).get();
      expect(categories, hasLength(14));
      expect(categories.where((c) => c.type == 'expense'), hasLength(8));
      expect(categories.where((c) => c.type == 'income'), hasLength(6));
      expect(categories.map((c) => c.name), containsAll(['餐饮', '工资', '其他']));
    });

    test('预置一个默认账本', () async {
      final ledger = await db.getDefaultLedger();
      expect(ledger, isNotNull);
      expect(ledger!.name, '日常账本');
      expect(ledger.isDefault, isTrue);
    });
  });

  group('记录查询', () {
    test('按月份查询并返回详情', () async {
      final ledger = (await db.getDefaultLedger())!;
      await insertRecord(db, ledger.id,
          amount: 25.5, type: 'expense', date: DateTime(2026, 5, 10), note: '午餐');

      final records = await db.getRecordsByMonth(ledger.id, 2026, 5);
      expect(records, hasLength(1));
      expect(records.first.amount, 25.5);
      expect(records.first.note, '午餐');
    });

    test('月份边界互不越界', () async {
      final ledger = (await db.getDefaultLedger())!;
      await insertRecord(db, ledger.id,
          amount: 10, type: 'expense', date: DateTime(2026, 4, 30));
      await insertRecord(db, ledger.id,
          amount: 20, type: 'expense', date: DateTime(2026, 5, 1));

      final may = await db.getRecordsByMonth(ledger.id, 2026, 5);
      final april = await db.getRecordsByMonth(ledger.id, 2026, 4);
      expect(may, hasLength(1));
      expect(may.single.amount, 20);
      expect(april, hasLength(1));
      expect(april.single.amount, 10);
    });
  });

  group('getDailyTotals', () {
    test('按「本地日」分组，返回键与前端查找键一致', () async {
      final ledger = (await db.getDefaultLedger())!;
      final day1 = DateTime(2026, 5, 10);
      final day2 = DateTime(2026, 5, 11);
      await insertRecord(db, ledger.id, amount: 10, type: 'expense', date: day1);
      await insertRecord(db, ledger.id, amount: 20, type: 'expense', date: day1);
      await insertRecord(db, ledger.id, amount: 5, type: 'income', date: day1);
      await insertRecord(db, ledger.id, amount: 30, type: 'expense', date: day2);

      final totals = await db.getDailyTotals(ledger.id, 2026, 5, 'expense');
      expect(
        totals,
        {
          day1.millisecondsSinceEpoch: 30.0,
          day2.millisecondsSinceEpoch: 30.0,
        },
      );
    });
  });

  group('统计查询', () {
    test('getMonthlyTotal 按类型汇总', () async {
      final ledger = (await db.getDefaultLedger())!;
      await insertRecord(db, ledger.id, amount: 25.5, type: 'expense', date: DateTime(2026, 5, 10));
      await insertRecord(db, ledger.id, amount: 30, type: 'expense', date: DateTime(2026, 5, 12));
      await insertRecord(db, ledger.id, amount: 100, type: 'income', date: DateTime(2026, 5, 1));

      expect(await db.getMonthlyTotal(ledger.id, 2026, 5, 'expense'), 55.5);
      expect(await db.getMonthlyTotal(ledger.id, 2026, 5, 'income'), 100.0);
    });

    test('getCategoryTotals 按分类分组', () async {
      final ledger = (await db.getDefaultLedger())!;
      await insertRecord(db, ledger.id,
          amount: 10, type: 'expense', date: DateTime(2026, 5, 10), categoryId: 1);
      await insertRecord(db, ledger.id,
          amount: 20, type: 'expense', date: DateTime(2026, 5, 11), categoryId: 2);
      await insertRecord(db, ledger.id,
          amount: 50, type: 'income', date: DateTime(2026, 5, 1), categoryId: 9);

      final expense = await db.getCategoryTotals(ledger.id, 2026, 5, 'expense');
      expect(expense, {1: 10.0, 2: 20.0});
      final income = await db.getCategoryTotals(ledger.id, 2026, 5, 'income');
      expect(income, {9: 50.0});
    });
  });

  group('预算', () {
    test('总预算与分类预算分开存取', () async {
      final ledger = (await db.getDefaultLedger())!;
      final month = '2026-05';
      await db.upsertBudget(BudgetsCompanion.insert(
        categoryId: const Value(null),
        ledgerId: ledger.id,
        amount: 1000,
        month: month,
      ));
      await db.upsertBudget(BudgetsCompanion.insert(
        categoryId: const Value(1),
        ledgerId: ledger.id,
        amount: 200,
        month: month,
      ));

      final budgets = await db.getBudgetsByMonth(ledger.id, month);
      expect(budgets, hasLength(2));
      final total = budgets.where((b) => b.categoryId == null).single;
      expect(total.amount, 1000);
      final category = budgets.where((b) => b.categoryId != null).single;
      expect(category.amount, 200);
    });
  });
}
