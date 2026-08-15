import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/providers/budget_provider.dart';
import 'package:onlyrecord/providers/category_provider.dart';
import 'package:onlyrecord/providers/ledger_provider.dart';
import 'package:onlyrecord/providers/record_provider.dart';
import 'package:onlyrecord/providers/statistics_provider.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('CategoryProvider 加载预置分类', () async {
    final provider = CategoryProvider(db);
    await provider.loadCategories();

    expect(provider.expenseCategories, hasLength(8));
    expect(provider.incomeCategories, hasLength(6));
    expect(provider.categoryMap, hasLength(14));
  });

  test('LedgerProvider 加载默认账本', () async {
    final provider = LedgerProvider(db);
    await provider.loadLedgers();

    expect(provider.ledgers, hasLength(1));
    expect(provider.currentLedger?.isDefault, isTrue);
  });

  test('LedgerProvider 新增并删除账本', () async {
    final provider = LedgerProvider(db);
    await provider.loadLedgers();

    await provider.addLedger(LedgersCompanion.insert(
      name: '旅行账本',
      icon: 'book',
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    expect(provider.ledgers, hasLength(2));

    final added = provider.ledgers.firstWhere((l) => l.name == '旅行账本');
    await provider.deleteLedger(added.id);
    expect(provider.ledgers, hasLength(1));
    expect(provider.ledgers.single.name, '日常账本');
  });

  test('RecordProvider 添加记录后更新汇总', () async {
    final provider = RecordProvider(db);
    final ledger = (await db.getDefaultLedger())!;
    provider.setLedger(ledger.id);
    await provider.loadRecords();

    await provider.addRecord(RecordsCompanion.insert(
      amount: 100,
      type: 'income',
      categoryId: 9,
      ledgerId: ledger.id,
      date: DateTime.now().millisecondsSinceEpoch,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    await provider.addRecord(RecordsCompanion.insert(
      amount: 30,
      type: 'expense',
      categoryId: 1,
      ledgerId: ledger.id,
      date: DateTime.now().millisecondsSinceEpoch,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));

    expect(provider.records, hasLength(2));
    expect(provider.totalIncome, 100);
    expect(provider.totalExpense, 30);
    expect(provider.balance, 70);
    expect(provider.recordsByDate.keys, hasLength(1));
  });

  test('BudgetProvider 保存总预算', () async {
    final provider = BudgetProvider(db);
    await provider.loadBudgets();
    final ledger = (await db.getDefaultLedger())!;

    await provider.saveBudget(BudgetsCompanion.insert(
      categoryId: const Value(null),
      ledgerId: ledger.id,
      amount: 5000,
      month: provider.currentMonth,
    ));

    expect(provider.totalBudget?.amount, 5000);
    expect(provider.categoryBudgets, isEmpty);
  });

  test('StatisticsProvider 汇总当月收支', () async {
    final ledger = (await db.getDefaultLedger())!;
    final now = DateTime.now();
    await db.insertRecord(RecordsCompanion.insert(
      amount: 50,
      type: 'expense',
      categoryId: 1,
      ledgerId: ledger.id,
      date: now.millisecondsSinceEpoch,
      createdAt: now.millisecondsSinceEpoch,
    ));
    await db.insertRecord(RecordsCompanion.insert(
      amount: 200,
      type: 'income',
      categoryId: 9,
      ledgerId: ledger.id,
      date: now.millisecondsSinceEpoch,
      createdAt: now.millisecondsSinceEpoch,
    ));

    final provider = StatisticsProvider(db);
    provider.setLedger(ledger.id);
    await provider.loadStatistics();

    expect(provider.totalIncome, 200);
    expect(provider.totalExpense, 50);
    expect(provider.expenseByCategory[1], 50);
    // 记录 date 含时分秒，但按「本地日」聚合到当天零点键
    final dayKey = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    expect(provider.dailyExpense[dayKey], 50);
  });
}
