# OnlyRecord 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 从零构建一款 Flutter 轻量记账 App，支持收支记录、统计图表、预算管理、多账本和 CSV 导入。

**Architecture:** Flutter + Drift (SQLite) + Provider 状态管理，纯本地数据存储，底部导航 4 Tab 结构。

**Tech Stack:** Flutter, Dart, Drift, Provider, fl_chart, csv

---

## 文件清单

| 文件 | 职责 |
|------|------|
| `lib/main.dart` | App 入口 |
| `lib/app.dart` | MaterialApp 配置、主题、路由、底部导航 |
| `lib/models/record.dart` | 收支记录 Drift 表定义 |
| `lib/models/category.dart` | 分类 Drift 表定义 |
| `lib/models/budget.dart` | 预算 Drift 表定义 |
| `lib/models/ledger.dart` | 账本 Drift 表定义 |
| `lib/database/app_database.dart` | 数据库定义 + SeedData |
| `lib/providers/record_provider.dart` | 记录状态管理 |
| `lib/providers/budget_provider.dart` | 预算状态管理 |
| `lib/providers/ledger_provider.dart` | 账本状态管理 |
| `lib/providers/statistics_provider.dart` | 统计数据状态管理 |
| `lib/screens/home_screen.dart` | 首页 |
| `lib/screens/add_record_screen.dart` | 添加记录页 |
| `lib/screens/statistics_screen.dart` | 统计图表页 |
| `lib/screens/budget_screen.dart` | 预算管理页 |
| `lib/screens/ledger_screen.dart` | 账本管理页 |
| `lib/widgets/record_list_tile.dart` | 记录列表项组件 |
| `lib/widgets/category_selector.dart` | 分类网格选择器 |
| `lib/widgets/pie_chart_widget.dart` | 饼图组件 |
| `lib/widgets/bar_chart_widget.dart` | 柱状图组件 |
| `lib/services/csv_import_service.dart` | CSV 导入服务 |
| `lib/services/statistics_service.dart` | 统计计算服务 |
| `lib/utils/constants.dart` | 颜色、图标等常量 |
| `lib/utils/formatters.dart` | 金额、日期格式化 |

---

## Task 1: Flutter 项目创建与依赖配置

**文件:**
- Create: `pubspec.yaml` (由 flutter create 生成，需修改)
- Create: `lib/main.dart`
- Create: `lib/app.dart`
- Create: `lib/utils/constants.dart`
- Create: `lib/utils/formatters.dart`

- [ ] **Step 1: 创建 Flutter 项目**

```bash
cd d:/python_project/LANG/onlyrecord
flutter create --project-name onlyrecord .
```

- [ ] **Step 2: 修改 pubspec.yaml 添加依赖**

```yaml
name: onlyrecord
description: A lightweight bookkeeping app.
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  drift: ^2.22.1
  sqlite3_flutter_libs: ^0.5.28
  provider: ^6.1.2
  fl_chart: ^0.69.2
  csv: ^6.0.0
  intl: ^0.19.0
  file_picker: ^8.0.0+1
  path_provider: ^2.1.4
  path: ^1.9.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  drift_dev: ^2.22.1
  build_runner: ^2.4.13
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 3: 创建项目目录结构**

```bash
mkdir -p lib/models lib/database lib/providers lib/screens lib/widgets lib/services lib/utils
mkdir -p test/providers test/services
```

- [ ] **Step 4: 写 constants.dart**

```dart
import 'package:flutter/material.dart';

class AppColors {
  static const Color income = Color(0xFF4CAF50);
  static const Color expense = Color(0xFFF44336);
  static const Color background = Color(0xFFF5F5F5);
  static const Color cardBackground = Colors.white;
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color divider = Color(0xFFE0E0E0);
}

class AppTextStyles {
  static const TextStyle amountLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
  );
  static const TextStyle amountMedium = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
  );
}
```

- [ ] **Step 5: 写 formatters.dart**

```dart
import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'zh_CN',
    symbol: '¥',
    decimalDigits: 2,
  );
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _monthFormat = DateFormat('yyyy年MM月');

  static String currency(double amount) => _currencyFormat.format(amount);
  static String date(DateTime date) => _dateFormat.format(date);
  static String month(DateTime date) => _monthFormat.format(date);
  static String dateGroup(DateTime date) => DateFormat('MM/dd').format(date);
}
```

- [ ] **Step 6: 写 main.dart 入口**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'database/app_database.dart';
import 'providers/record_provider.dart';
import 'providers/ledger_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/statistics_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();

  runApp(
    MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: database),
        ChangeNotifierProvider(create: (_) => RecordProvider(database)),
        ChangeNotifierProvider(create: (_) => LedgerProvider(database)),
        ChangeNotifierProvider(create: (_) => BudgetProvider(database)),
        ChangeNotifierProvider(create: (_) => StatisticsProvider(database)),
      ],
      child: const OnlyRecordApp(),
    ),
  );
}
```

- [ ] **Step 7: 写 app.dart 框架壳**

```dart
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/ledger_screen.dart';
import 'screens/add_record_screen.dart';
import 'utils/constants.dart';

class OnlyRecordApp extends StatelessWidget {
  const OnlyRecordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OnlyRecord',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    StatisticsScreen(),
    BudgetScreen(),
    LedgerScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddRecordScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home, '首页', 0),
            _buildNavItem(Icons.bar_chart, '统计', 1),
            const SizedBox(width: 48),
            _buildNavItem(Icons.account_balance_wallet, '预算', 2),
            _buildNavItem(Icons.book, '账本', 3),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.blue : Colors.grey, size: 24),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: isSelected ? Colors.blue : Colors.grey)),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 8: 验证项目能运行**

```bash
flutter pub get
flutter analyze
```

- [ ] **Step 9: 提交**

```bash
git init
git add -A
git commit -m "chore: init Flutter project with dependencies and app shell"
```

---

## Task 2: Drift 数据库表定义

**文件:**
- Create: `lib/models/category.dart`
- Create: `lib/models/ledger.dart`
- Create: `lib/models/record.dart`
- Create: `lib/models/budget.dart`
- Create: `lib/database/app_database.dart`

- [ ] **Step 1: 写 category.dart 表定义**

```dart
import 'package:drift/drift.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 20)();
  TextColumn get icon => text()();
  TextColumn get color => text()();
  TextColumn get type => text()(); // "income" or "expense"
}
```

- [ ] **Step 2: 写 ledger.dart 表定义**

```dart
import 'package:drift/drift.dart';

class Ledgers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 20)();
  TextColumn get icon => text()();
  IntColumn get createdAt => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}
```

- [ ] **Step 3: 写 record.dart 表定义**

```dart
import 'package:drift/drift.dart';
import 'category.dart';
import 'ledger.dart';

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
```

- [ ] **Step 4: 写 budget.dart 表定义**

```dart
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
```

- [ ] **Step 5: 写 app_database.dart**

```dart
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

import '../models/category.dart';
import '../models/ledger.dart';
import '../models/record.dart';
import '../models/budget.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Categories, Ledgers, Records, Budgets])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedData();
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
  Future<List<Record>> getRecordsByMonth(int ledgerId, int year, int month) {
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

  Future<bool> deleteRecord(int id) async {
    return (delete(records)..where((r) => r.id.equals(id))).go().isGreaterThan(0, 0);
  }

  // 分类查询
  Future<List<Category>> getCategoriesByType(String type) {
    return (select(categories)..where((c) => c.type.equals(type))).get();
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
    final amountSum = records.amount.sum();
    final query = selectOnly(records)
      ..addColumns([records.date, amountSum])
      ..where(records.ledgerId.equals(ledgerId))
      ..where(records.type.equals(type))
      ..where(records.date.isBiggerOrEqualValue(start))
      ..where(records.date.isSmallerThanValue(end))
      ..groupBy([records.date]);
    final rows = await query.get();
    return {
      for (final row in rows) row.read(records.date)!: row.read(amountSum) ?? 0.0,
    };
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'onlyrecord.db'));
    return NativeDatabase.createInBackground(file);
  });
}
```

- [ ] **Step 6: 运行 build_runner 生成代码**

```bash
dart run build_runner build --delete-conflicting-outputs
```

- [ ] **Step 7: 验证无编译错误**

```bash
flutter analyze
```

- [ ] **Step 8: 提交**

```bash
git add lib/models/ lib/database/
git commit -m "feat: add Drift database schema with 4 tables and seed data"
```

---

## Task 3: Provider 状态管理层

**文件:**
- Create: `lib/providers/record_provider.dart`
- Create: `lib/providers/ledger_provider.dart`
- Create: `lib/providers/budget_provider.dart`
- Create: `lib/providers/statistics_provider.dart`

- [ ] **Step 1: 写 record_provider.dart**

```dart
import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import '../database/app_database.dart';

class RecordProvider extends ChangeNotifier {
  final AppDatabase _db;
  List<Record> _records = [];
  int _currentLedgerId = 1;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  RecordProvider(this._db) {
    loadRecords();
  }

  List<Record> get records => _records;
  int get currentLedgerId => _currentLedgerId;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  double get totalIncome => _records
      .where((r) => r.type == 'income')
      .fold(0.0, (sum, r) => sum + r.amount);

  double get totalExpense => _records
      .where((r) => r.type == 'expense')
      .fold(0.0, (sum, r) => sum + r.amount);

  double get balance => totalIncome - totalExpense;

  Map<DateTime, List<Record>> get recordsByDate {
    final map = <DateTime, List<Record>>{};
    for (final record in _records) {
      final date = DateTime.fromMillisecondsSinceEpoch(record.date);
      final key = DateTime(date.year, date.month, date.day);
      map.putIfAbsent(key, () => []).add(record);
    }
    return map;
  }

  Future<void> loadRecords() async {
    _records = await _db.getRecordsByMonth(
        _currentLedgerId, _selectedYear, _selectedMonth);
    notifyListeners();
  }

  void setLedger(int ledgerId) {
    _currentLedgerId = ledgerId;
    loadRecords();
  }

  void setMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    loadRecords();
  }

  Future<void> addRecord(RecordsCompanion entry) async {
    await _db.insertRecord(entry);
    await loadRecords();
  }

  Future<void> deleteRecord(int id) async {
    await _db.deleteRecord(id);
    await loadRecords();
  }
}
```

- [ ] **Step 2: 写 ledger_provider.dart**

```dart
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';

class LedgerProvider extends ChangeNotifier {
  final AppDatabase _db;
  List<Ledger> _ledgers = [];
  Ledger? _currentLedger;

  LedgerProvider(this._db) {
    loadLedgers();
  }

  List<Ledger> get ledgers => _ledgers;
  Ledger? get currentLedger => _currentLedger;

  Future<void> loadLedgers() async {
    _ledgers = await _db.getAllLedgers();
    _currentLedger ??= await _db.getDefaultLedger();
    notifyListeners();
  }

  void setCurrentLedger(Ledger ledger) {
    _currentLedger = ledger;
    notifyListeners();
  }

  Future<void> addLedger(LedgersCompanion entry) async {
    await _db.insertLedger(entry);
    await loadLedgers();
  }

  Future<void> updateLedger(LedgersCompanion entry) async {
    await _db.updateLedger(entry);
    await loadLedgers();
  }

  Future<void> deleteLedger(int id) async {
    await _db.deleteLedgerById(id);
    await loadLedgers();
  }
}
```

- [ ] **Step 3: 写 budget_provider.dart**

```dart
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';

class BudgetProvider extends ChangeNotifier {
  final AppDatabase _db;
  List<Budget> _budgets = [];
  int _currentLedgerId = 1;
  String _currentMonth =
      '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';

  BudgetProvider(this._db);

  List<Budget> get budgets => _budgets;
  String get currentMonth => _currentMonth;

  Budget? get totalBudget => _budgets
      .where((b) => b.categoryId == null)
      .cast<Budget?>()
      .firstOrNull;

  List<Budget> get categoryBudgets =>
      _budgets.where((b) => b.categoryId != null).toList();

  void setMonth(String month) {
    _currentMonth = month;
    loadBudgets();
  }

  void setLedger(int ledgerId) {
    _currentLedgerId = ledgerId;
    loadBudgets();
  }

  Future<void> loadBudgets() async {
    _budgets =
        await _db.getBudgetsByMonth(_currentLedgerId, _currentMonth);
    notifyListeners();
  }

  Future<void> saveBudget(BudgetsCompanion entry) async {
    await _db.upsertBudget(entry);
    await loadBudgets();
  }
}
```

- [ ] **Step 4: 写 statistics_provider.dart**

```dart
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';

class StatisticsProvider extends ChangeNotifier {
  final AppDatabase _db;
  int _currentLedgerId = 1;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  double _totalIncome = 0;
  double _totalExpense = 0;
  Map<int, double> _expenseByCategory = {};
  Map<int, double> _incomeByCategory = {};
  Map<int, double> _dailyExpense = {};

  StatisticsProvider(this._db) {
    loadStatistics();
  }

  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  Map<int, double> get expenseByCategory => _expenseByCategory;
  Map<int, double> get incomeByCategory => _incomeByCategory;
  Map<int, double> get dailyExpense => _dailyExpense;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  void setMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    loadStatistics();
  }

  void setLedger(int ledgerId) {
    _currentLedgerId = ledgerId;
    loadStatistics();
  }

  Future<void> loadStatistics() async {
    _totalIncome = await _db.getMonthlyTotal(
        _currentLedgerId, _selectedYear, _selectedMonth, 'income');
    _totalExpense = await _db.getMonthlyTotal(
        _currentLedgerId, _selectedYear, _selectedMonth, 'expense');
    _expenseByCategory = await _db.getCategoryTotals(
        _currentLedgerId, _selectedYear, _selectedMonth, 'expense');
    _incomeByCategory = await _db.getCategoryTotals(
        _currentLedgerId, _selectedYear, _selectedMonth, 'income');
    _dailyExpense = await _db.getDailyTotals(
        _currentLedgerId, _selectedYear, _selectedMonth, 'expense');
    notifyListeners();
  }
}
```

- [ ] **Step 5: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 6: 提交**

```bash
git add lib/providers/
git commit -m "feat: add Provider state management layer"
```

---

## Task 4: 首页和记录列表

**文件:**
- Create: `lib/widgets/record_list_tile.dart`
- Create: `lib/screens/home_screen.dart`
- Modify: `lib/app.dart` (取消 HomeScreen 占位，使用真实实现)

- [ ] **Step 1: 写 record_list_tile.dart 组件**

```dart
import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class RecordListTile extends StatelessWidget {
  final Record record;
  final Category? category;
  final VoidCallback? onDelete;

  const RecordListTile({
    super.key,
    required this.record,
    this.category,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = record.type == 'expense';
    final color = isExpense ? AppColors.expense : AppColors.income;
    final prefix = isExpense ? '-' : '+';
    final iconData = _getIconData(category?.icon ?? 'more_horiz');
    final categoryColor = Color(
      int.parse((category?.color ?? '#9E9E9E').substring(1), radix: 16) +
          0xFF000000,
    );

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: categoryColor.withOpacity(0.15),
        child: Icon(iconData, color: categoryColor, size: 20),
      ),
      title: Text(category?.name ?? '未分类'),
      subtitle: record.note != null && record.note!.isNotEmpty
          ? Text(record.note!,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))
          : null,
      trailing: Text(
        '$prefix${Formatters.currency(record.amount)}',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      onLongPress: onDelete,
    );
  }

  IconData _getIconData(String iconName) {
    const iconMap = {
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'shopping_cart': Icons.shopping_cart,
      'sports_esports': Icons.sports_esports,
      'home': Icons.home,
      'local_hospital': Icons.local_hospital,
      'school': Icons.school,
      'more_horiz': Icons.more_horiz,
      'account_balance': Icons.account_balance,
      'emoji_events': Icons.emoji_events,
      'work': Icons.work,
      'trending_up': Icons.trending_up,
      'redeem': Icons.redeem,
      'book': Icons.book,
    };
    return iconMap[iconName] ?? Icons.more_horiz;
  }
}
```

- [ ] **Step 2: 写 home_screen.dart**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/app_database.dart';
import '../providers/record_provider.dart';
import '../providers/ledger_provider.dart';
import '../widgets/record_list_tile.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<int, Category> _categoryMap = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final db = context.read<AppDatabase>();
    final categories = await db.select(db.categories).get();
    setState(() {
      _categoryMap = {for (final c in categories) c.id: c};
    });
  }

  @override
  Widget build(BuildContext context) {
    final recordProvider = context.watch<RecordProvider>();
    final ledgerProvider = context.watch<LedgerProvider>();
    final records = recordProvider.records;
    final recordsByDate = recordProvider.recordsByDate;
    final sortedDates = recordsByDate.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: Text(ledgerProvider.currentLedger?.name ?? 'OnlyRecord'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () => _showMonthPicker(context),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryCard(recordProvider),
          Expanded(
            child: records.isEmpty
                ? const Center(child: Text('暂无记录，点击 + 添加'))
                : ListView.builder(
                    itemCount: sortedDates.length,
                    itemBuilder: (context, index) {
                      final date = sortedDates[index];
                      final dayRecords = recordsByDate[date]!;
                      final dayExpense = dayRecords
                          .where((r) => r.type == 'expense')
                          .fold(0.0, (s, r) => s + r.amount);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(Formatters.dateGroup(date),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary)),
                                Text(
                                    '支出 ${Formatters.currency(dayExpense)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          ...dayRecords.map((record) => RecordListTile(
                                record: record,
                                category: _categoryMap[record.categoryId],
                                onDelete: () =>
                                    _confirmDelete(context, record.id),
                              )),
                          const Divider(height: 1),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(RecordProvider provider) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSummaryItem('收入', provider.totalIncome, AppColors.income),
            Container(width: 1, height: 40, color: AppColors.divider),
            _buildSummaryItem('支出', provider.totalExpense, AppColors.expense),
            Container(width: 1, height: 40, color: AppColors.divider),
            _buildSummaryItem('结余', provider.balance,
                provider.balance >= 0 ? AppColors.income : AppColors.expense),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(Formatters.currency(amount),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  void _showMonthPicker(BuildContext context) async {
    final provider = context.read<RecordProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(provider.selectedYear, provider.selectedMonth),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      provider.setMonth(picked.year, picked.month);
      context.read<StatisticsProvider>().setMonth(picked.year, picked.month);
    }
  }

  void _confirmDelete(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要删除这条记录吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              context.read<RecordProvider>().deleteRecord(id);
              Navigator.pop(ctx);
            },
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
```

注意：HomeScreen 中导入了 StatisticsProvider，需要在 import 中加上。实际文件中确保 import 正确。

- [ ] **Step 3: 更新 app.dart 中的 import**

确保 app.dart 中导入了真实的 HomeScreen（不是占位）。

- [ ] **Step 4: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 5: 提交**

```bash
git add lib/screens/home_screen.dart lib/widgets/record_list_tile.dart
git commit -m "feat: add home screen with record list and monthly summary"
```

---

## Task 5: 添加记录页面

**文件:**
- Create: `lib/widgets/category_selector.dart`
- Create: `lib/screens/add_record_screen.dart`

- [ ] **Step 1: 写 category_selector.dart 组件**

```dart
import 'package:flutter/material.dart';
import '../database/app_database.dart';

class CategorySelector extends StatelessWidget {
  final List<Category> categories;
  final int? selectedCategoryId;
  final ValueChanged<int> onSelected;

  const CategorySelector({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 1.0,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        final isSelected = cat.id == selectedCategoryId;
        final color = Color(
          int.parse(cat.color.substring(1), radix: 16) + 0xFF000000,
        );

        return GestureDetector(
          onTap: () => onSelected(cat.id),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    isSelected ? color : color.withOpacity(0.15),
                child: Icon(
                  _getIconData(cat.icon),
                  color: isSelected ? Colors.white : color,
                  size: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cat.name,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? color : Colors.grey[600],
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _getIconData(String iconName) {
    const iconMap = {
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'shopping_cart': Icons.shopping_cart,
      'sports_esports': Icons.sports_esports,
      'home': Icons.home,
      'local_hospital': Icons.local_hospital,
      'school': Icons.school,
      'more_horiz': Icons.more_horiz,
      'account_balance': Icons.account_balance,
      'emoji_events': Icons.emoji_events,
      'work': Icons.work,
      'trending_up': Icons.trending_up,
      'redeem': Icons.redeem,
      'book': Icons.book,
    };
    return iconMap[iconName] ?? Icons.more_horiz;
  }
}
```

- [ ] **Step 2: 写 add_record_screen.dart**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import '../database/app_database.dart';
import '../providers/record_provider.dart';
import '../widgets/category_selector.dart';
import '../utils/constants.dart';

class AddRecordScreen extends StatefulWidget {
  const AddRecordScreen({super.key});

  @override
  State<AddRecordScreen> createState() => _AddRecordScreenState();
}

class _AddRecordScreenState extends State<AddRecordScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  int? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();
  List<Category> _expenseCategories = [];
  List<Category> _incomeCategories = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final db = context.read<AppDatabase>();
    final expense = await db.getCategoriesByType('expense');
    final income = await db.getCategoriesByType('income');
    setState(() {
      _expenseCategories = expense;
      _incomeCategories = income;
      if (_selectedCategoryId == null && expense.isNotEmpty) {
        _selectedCategoryId = expense.first.id;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _isExpense => _tabController.index == 0;

  List<Category> get _currentCategories =>
      _isExpense ? _expenseCategories : _incomeCategories;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('添加记录'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '支出'),
            Tab(text: '收入'),
          ],
          onTap: (index) {
            setState(() {
              _selectedCategoryId = null;
              if (index == 0 && _expenseCategories.isNotEmpty) {
                _selectedCategoryId = _expenseCategories.first.id;
              } else if (index == 1 && _incomeCategories.isNotEmpty) {
                _selectedCategoryId = _incomeCategories.first.id;
              }
            });
          },
        ),
      ),
      body: Column(
        children: [
          // 金额输入
          Padding(
            padding: const EdgeInsets.all(24),
            child: TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '0.00',
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 8),
                  child: Text('¥',
                      style: TextStyle(
                          fontSize: 28, color: Colors.grey[400])),
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          const Divider(height: 1),
          // 分类选择
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('选择分类',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  CategorySelector(
                    categories: _currentCategories,
                    selectedCategoryId: _selectedCategoryId,
                    onSelected: (id) =>
                        setState(() => _selectedCategoryId = id),
                  ),
                  const SizedBox(height: 16),
                  // 备注
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: '备注（可选）',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.edit_note),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 日期
                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: Text(
                        '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          // 保存按钮
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saveRecord,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isExpense ? AppColors.expense : AppColors.income,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('保存', style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _saveRecord() {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请输入金额')));
      return;
    }
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请输入有效金额')));
      return;
    }
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请选择分类')));
      return;
    }

    final provider = context.read<RecordProvider>();
    final entry = RecordsCompanion.insert(
      amount: amount,
      type: _isExpense ? 'expense' : 'income',
      categoryId: _selectedCategoryId!,
      ledgerId: provider.currentLedgerId,
      note: Value(_noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim()),
      date: _selectedDate.millisecondsSinceEpoch,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    provider.addRecord(entry).then((_) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('记录已保存')));
    });
  }
}
```

- [ ] **Step 3: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 4: 提交**

```bash
git add lib/screens/add_record_screen.dart lib/widgets/category_selector.dart
git commit -m "feat: add record creation screen with category selector"
```

---

## Task 6: 统计图表页面

**文件:**
- Create: `lib/widgets/pie_chart_widget.dart`
- Create: `lib/widgets/bar_chart_widget.dart`
- Create: `lib/screens/statistics_screen.dart`

- [ ] **Step 1: 写 pie_chart_widget.dart**

```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/app_database.dart';
import '../utils/formatters.dart';

class PieChartWidget extends StatelessWidget {
  final Map<int, double> data;
  final Map<int, Category> categoryMap;
  final double total;

  const PieChartWidget({
    super.key,
    required this.data,
    required this.categoryMap,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('暂无数据')),
      );
    }

    final sections = data.entries.map((entry) {
      final category = categoryMap[entry.key];
      final color = category != null
          ? Color(
              int.parse(category.color.substring(1), radix: 16) + 0xFF000000)
          : Colors.grey;
      final percentage = total > 0 ? (entry.value / total * 100) : 0;

      return PieChartSectionData(
        value: entry.value,
        color: color,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 80,
        titleStyle: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return SizedBox(
      height: 200,
      child: PieChart(
        PieChartData(
          sections: sections,
          sectionsSpace: 2,
          centerSpaceRadius: 40,
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: 写 bar_chart_widget.dart**

```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/constants.dart';

class BarChartWidget extends StatelessWidget {
  final Map<int, double> dailyData;
  final int year;
  final int month;

  const BarChartWidget({
    super.key,
    required this.dailyData,
    required this.year,
    required this.month,
  });

  @override
  Widget build(BuildContext context) {
    if (dailyData.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('暂无数据')),
      );
    }

    final daysInMonth = DateTime(year, month + 1, 0).day;
    final barGroups = <BarChartGroupData>[];

    for (int day = 1; day <= daysInMonth; day++) {
      final timestamp = DateTime(year, month, day).millisecondsSinceEpoch;
      final amount = dailyData[timestamp] ?? 0;
      if (amount > 0) {
        barGroups.add(
          BarChartGroupData(x: day, barRods: [
            BarChartRodData(
              toY: amount,
              color: AppColors.expense,
              width: 8,
              borderRadius: BorderRadius.circular(4),
            ),
          ]),
        );
      }
    }

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          barGroups: barGroups,
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 5,
                getTitlesWidget: (value, meta) {
                  return Text('${value.toInt()}日',
                      style: const TextStyle(fontSize: 10));
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 写 statistics_screen.dart**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/app_database.dart';
import '../providers/statistics_provider.dart';
import '../widgets/pie_chart_widget.dart';
import '../widgets/bar_chart_widget.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<int, Category> _categoryMap = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final db = context.read<AppDatabase>();
    final categories = await db.select(db.categories).get();
    setState(() {
      _categoryMap = {for (final c in categories) c.id: c};
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatisticsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${stats.selectedYear}年${stats.selectedMonth.toString().padLeft(2, '0')}月统计'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: '支出分析'), Tab(text: '收入分析')],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 概览卡片
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildOverviewItem(
                        '收入', stats.totalIncome, AppColors.income),
                    Container(width: 1, height: 40, color: AppColors.divider),
                    _buildOverviewItem(
                        '支出', stats.totalExpense, AppColors.expense),
                    Container(width: 1, height: 40, color: AppColors.divider),
                    _buildOverviewItem(
                        '结余',
                        stats.totalIncome - stats.totalExpense,
                        (stats.totalIncome - stats.totalExpense) >= 0
                            ? AppColors.income
                            : AppColors.expense),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 饼图
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('分类占比',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TabBarView(
                      controller: _tabController,
                      children: [
                        PieChartWidget(
                          data: stats.expenseByCategory,
                          categoryMap: _categoryMap,
                          total: stats.totalExpense,
                        ),
                        PieChartWidget(
                          data: stats.incomeByCategory,
                          categoryMap: _categoryMap,
                          total: stats.totalIncome,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 柱状图
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('每日支出趋势',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    BarChartWidget(
                      dailyData: stats.dailyExpense,
                      year: stats.selectedYear,
                      month: stats.selectedMonth,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 分类排行
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('分类排行',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _buildCategoryRanking(stats),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(Formatters.currency(amount),
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildCategoryRanking(StatisticsProvider stats) {
    if (stats.expenseByCategory.isEmpty) {
      return const Center(child: Text('暂无数据'));
    }
    final sorted = stats.expenseByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: sorted.map((entry) {
        final category = _categoryMap[entry.key];
        final color = category != null
            ? Color(
                int.parse(category.color.substring(1), radix: 16) + 0xFF000000)
            : Colors.grey;
        final percentage = stats.totalExpense > 0
            ? (entry.value / stats.totalExpense * 100)
            : 0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withOpacity(0.15),
                child: Icon(Icons.category, color: color, size: 16),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(category?.name ?? '未分类'),
                        Text(Formatters.currency(entry.value),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
```

- [ ] **Step 4: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 5: 提交**

```bash
git add lib/screens/statistics_screen.dart lib/widgets/pie_chart_widget.dart lib/widgets/bar_chart_widget.dart
git commit -m "feat: add statistics screen with pie chart, bar chart and ranking"
```

---

## Task 7: 预算管理页面

**文件:**
- Create: `lib/screens/budget_screen.dart`

- [ ] **Step 1: 写 budget_screen.dart**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import '../database/app_database.dart';
import '../providers/budget_provider.dart';
import '../providers/statistics_provider.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  Map<int, Category> _categoryMap = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadCategories();
    context.read<BudgetProvider>().loadBudgets();
  }

  Future<void> _loadCategories() async {
    final db = context.read<AppDatabase>();
    final categories = await db.select(db.categories).get();
    setState(() {
      _categoryMap = {for (final c in categories) c.id: c};
    });
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final statsProvider = context.watch<StatisticsProvider>();
    final totalBudget = budgetProvider.totalBudget;
    final categoryBudgets = budgetProvider.categoryBudgets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('预算管理'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddBudgetDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 总预算卡片
            if (totalBudget != null)
              _buildBudgetCard(
                title: '月度总预算',
                budget: totalBudget.amount,
                spent: statsProvider.totalExpense,
                color: Colors.blue,
              )
            else
              Card(
                child: ListTile(
                  leading: const Icon(Icons.add_circle_outline),
                  title: const Text('设置月度总预算'),
                  onTap: () => _showAddBudgetDialog(context, isTotal: true),
                ),
              ),
            const SizedBox(height: 16),
            // 分类预算列表
            if (categoryBudgets.isNotEmpty) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('分类预算',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              ...categoryBudgets.map((budget) {
                final spent =
                    statsProvider.expenseByCategory[budget.categoryId] ?? 0;
                final category = _categoryMap[budget.categoryId];
                final color = category != null
                    ? Color(int.parse(category.color.substring(1), radix: 16) +
                        0xFF000000)
                    : Colors.grey;
                return _buildBudgetCard(
                  title: category?.name ?? '未分类',
                  budget: budget.amount,
                  spent: spent,
                  color: color,
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetCard({
    required String title,
    required double budget,
    required double spent,
    required Color color,
  }) {
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = spent > budget && budget > 0;
    final remaining = budget - spent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  '${Formatters.currency(spent)} / ${Formatters.currency(budget)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: isOverBudget ? AppColors.expense : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation(
                    isOverBudget ? AppColors.expense : color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isOverBudget
                  ? '已超支 ${Formatters.currency(-remaining)}'
                  : '剩余 ${Formatters.currency(remaining)}',
              style: TextStyle(
                fontSize: 12,
                color: isOverBudget ? AppColors.expense : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBudgetDialog(BuildContext context, {bool isTotal = false}) {
    final amountController = TextEditingController();
    int? selectedCategoryId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isTotal ? '设置总预算' : '添加分类预算'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isTotal)
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: '选择分类'),
                  items: _categoryMap.values
                      .where((c) => c.type == 'expense')
                      .map((c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => selectedCategoryId = v),
                ),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '预算金额',
                  prefixText: '¥ ',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            TextButton(
              onPressed: () {
                final amount = double.tryParse(amountController.text);
                if (amount == null || amount <= 0) return;
                if (!isTotal && selectedCategoryId == null) return;

                final budgetProvider = context.read<BudgetProvider>();
                final entry = BudgetsCompanion.insert(
                  categoryId: Value(isTotal ? null : selectedCategoryId),
                  ledgerId: budgetProvider._currentLedgerId,
                  amount: amount,
                  month: budgetProvider.currentMonth,
                );
                budgetProvider.saveBudget(entry);
                Navigator.pop(ctx);
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }
}
```

注意：此文件中引用了 BudgetProvider 的 `_currentLedgerId` 私有字段，需要将其改为 getter 或通过其他方式暴露。将 BudgetProvider 中的 `_currentLedgerId` 添加 getter：

```dart
int get currentLedgerId => _currentLedgerId;
```

- [ ] **Step 2: 更新 budget_provider.dart 添加 getter**

在 BudgetProvider 类中添加：
```dart
int get currentLedgerId => _currentLedgerId;
```

- [ ] **Step 3: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 4: 提交**

```bash
git add lib/screens/budget_screen.dart lib/providers/budget_provider.dart
git commit -m "feat: add budget management screen with progress tracking"
```

---

## Task 8: 账本管理页面

**文件:**
- Create: `lib/screens/ledger_screen.dart`

- [ ] **Step 1: 写 ledger_screen.dart**

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import '../database/app_database.dart';
import '../providers/ledger_provider.dart';
import '../providers/record_provider.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class LedgerScreen extends StatelessWidget {
  const LedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ledgerProvider = context.watch<LedgerProvider>();
    final ledgers = ledgerProvider.ledgers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('账本管理'),
        centerTitle: true,
      ),
      body: ledgers.isEmpty
          ? const Center(child: Text('暂无账本'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: ledgers.length,
              itemBuilder: (context, index) {
                final ledger = ledgers[index];
                final isCurrent = ledgerProvider.currentLedger?.id == ledger.id;
                return Card(
                  elevation: isCurrent ? 4 : 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: isCurrent
                        ? const BorderSide(color: Colors.blue, width: 2)
                        : BorderSide.none,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          isCurrent ? Colors.blue.withOpacity(0.1) : Colors.grey[100],
                      child: Icon(
                        _getIconData(ledger.icon),
                        color: isCurrent ? Colors.blue : Colors.grey,
                      ),
                    ),
                    title: Text(ledger.name,
                        style: TextStyle(
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.normal)),
                    subtitle: Text(ledger.isDefault ? '默认账本' : ''),
                    trailing: isCurrent
                        ? const Icon(Icons.check_circle, color: Colors.blue)
                        : null,
                    onTap: () {
                      ledgerProvider.setCurrentLedger(ledger);
                      context
                          .read<RecordProvider>()
                          .setLedger(ledger.id);
                      context
                          .read<StatisticsProvider>()
                          .setLedger(ledger.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('已切换到「${ledger.name}」')));
                    },
                    onLongPress: () =>
                        _showEditDialog(context, ledger),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'ledger_fab',
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  IconData _getIconData(String iconName) {
    const iconMap = {
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'shopping_cart': Icons.shopping_cart,
      'sports_esports': Icons.sports_esports,
      'home': Icons.home,
      'local_hospital': Icons.local_hospital,
      'school': Icons.school,
      'more_horiz': Icons.more_horiz,
      'account_balance': Icons.account_balance,
      'emoji_events': Icons.emoji_events,
      'work': Icons.work,
      'trending_up': Icons.trending_up,
      'redeem': Icons.redeem,
      'book': Icons.book,
    };
    return iconMap[iconName] ?? Icons.book;
  }

  void _showAddDialog(BuildContext context) {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建账本'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: '账本名称',
            hintText: '例如：旅行账本',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final entry = LedgersCompanion.insert(
                name: name,
                icon: 'book',
                createdAt: DateTime.now().millisecondsSinceEpoch,
              );
              context.read<LedgerProvider>().addLedger(entry);
              Navigator.pop(ctx);
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, Ledger ledger) {
    final nameController = TextEditingController(text: ledger.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑账本'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: '账本名称'),
          autofocus: true,
        ),
        actions: [
          if (!ledger.isDefault)
            TextButton(
              onPressed: () {
                context.read<LedgerProvider>().deleteLedger(ledger.id);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('账本已删除')));
              },
              child: const Text('删除', style: TextStyle(color: Colors.red)),
            ),
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final entry = LedgersCompanion(
                id: Value(ledger.id),
                name: Value(name),
                icon: Value(ledger.icon),
                createdAt: Value(ledger.createdAt),
              );
              context.read<LedgerProvider>().updateLedger(entry);
              Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}
```

注意：LedgerScreen 使用了 StatisticsProvider，确保 import 正确：
```dart
import '../providers/statistics_provider.dart';
```

- [ ] **Step 2: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 3: 提交**

```bash
git add lib/screens/ledger_screen.dart
git commit -m "feat: add ledger management screen with CRUD operations"
```

---

## Task 9: CSV 导入服务

**文件:**
- Create: `lib/services/csv_import_service.dart`

- [ ] **Step 1: 写 csv_import_service.dart**

```dart
import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import '../database/app_database.dart';

class ImportResult {
  final int successCount;
  final int skipCount;
  final List<String> errors;

  ImportResult({
    required this.successCount,
    required this.skipCount,
    required this.errors,
  });
}

class CsvImportService {
  final AppDatabase db;

  CsvImportService(this.db);

  Future<ImportResult> importAlipay(File file, int ledgerId) async {
    final content = await file.readAsString(encoding: const Utf8Codec());
    final rows = const CsvToListConverter().convert(content, eol: '\n');

    if (rows.length < 4) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['文件内容不完整']);
    }

    // 支付宝账单：前几行是表头信息，第 4 行开始是数据头
    int headerIndex = -1;
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString()).toList();
      if (row.contains('交易时间') || row.contains('交易创建时间')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['未找到支付宝账单表头']);
    }

    final header = rows[headerIndex].map((e) => e.toString().trim()).toList();
    final timeIndex = header.indexWhere((h) => h.contains('交易时间') || h.contains('创建时间'));
    final categoryIndex = header.indexWhere((h) => h.contains('交易分类'));
    final typeIndex = header.indexWhere((h) => h.contains('收/支'));
    final amountIndex = header.indexWhere((h) => h == '金额' || h.contains('金额（元）'));
    final noteIndex = header.indexWhere((h) => h.contains('商品说明'));

    int successCount = 0;
    int skipCount = 0;
    List<String> errors = [];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString().trim()).toList();
      if (row.length <= amountIndex || row[amountIndex].isEmpty) continue;

      try {
        final typeStr = typeIndex >= 0 && typeIndex < row.length
            ? row[typeIndex]
            : '';
        final amount = double.tryParse(row[amountIndex]);
        if (amount == null || amount <= 0) {
          skipCount++;
          continue;
        }

        String type = 'expense';
        if (typeStr.contains('收入')) type = 'income';

        int categoryId = await _getCategoryId(type, categoryIndex >= 0 ? row[categoryIndex] : null);

        DateTime? date;
        if (timeIndex >= 0 && timeIndex < row.length) {
          date = _parseDate(row[timeIndex]);
        }
        date ??= DateTime.now();

        String? note;
        if (noteIndex >= 0 && noteIndex < row.length) {
          note = row[noteIndex].isNotEmpty ? row[noteIndex] : null;
        }

        await db.insertRecord(RecordsCompanion.insert(
          amount: amount.abs(),
          type: type,
          categoryId: categoryId,
          ledgerId: ledgerId,
          note: Value(note),
          date: date.millisecondsSinceEpoch,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ));

        successCount++;
      } catch (e) {
        errors.add('第 ${i + 1} 行: $e');
        skipCount++;
      }
    }

    return ImportResult(
      successCount: successCount,
      skipCount: skipCount,
      errors: errors,
    );
  }

  Future<ImportResult> importWechat(File file, int ledgerId) async {
    final content = await file.readAsString(encoding: const Utf8Codec());
    final rows = const CsvToListConverter().convert(content, eol: '\n');

    if (rows.length < 4) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['文件内容不完整']);
    }

    // 微信账单：前几行是概览信息
    int headerIndex = -1;
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString()).toList();
      if (row.contains('交易时间')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['未找到微信账单表头']);
    }

    final header = rows[headerIndex].map((e) => e.toString().trim()).toList();
    final timeIndex = header.indexOf('交易时间');
    final categoryIndex = header.indexOf('交易类型');
    final typeIndex = header.indexWhere((h) => h.contains('收/支'));
    final amountIndex = header.indexWhere((h) => h.contains('金额(元)'));
    final noteIndex = header.indexWhere((h) => h.contains('商品'));

    int successCount = 0;
    int skipCount = 0;
    List<String> errors = [];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString().trim()).toList();
      if (row.length <= amountIndex) continue;

      try {
        final typeStr = typeIndex >= 0 && typeIndex < row.length
            ? row[typeIndex]
            : '';
        final amountStr = row[amountIndex].replaceAll(RegExp(r'[¥￥\s]'), '');
        final amount = double.tryParse(amountStr);
        if (amount == null || amount <= 0) {
          skipCount++;
          continue;
        }

        String type = 'expense';
        if (typeStr.contains('收入') || typeStr.contains('+')) type = 'income';

        int categoryId = await _getCategoryId(type, categoryIndex >= 0 ? row[categoryIndex] : null);

        DateTime? date;
        if (timeIndex >= 0 && timeIndex < row.length) {
          date = _parseDate(row[timeIndex]);
        }
        date ??= DateTime.now();

        String? note;
        if (noteIndex >= 0 && noteIndex < row.length) {
          note = row[noteIndex].isNotEmpty ? row[noteIndex] : null;
        }

        await db.insertRecord(RecordsCompanion.insert(
          amount: amount.abs(),
          type: type,
          categoryId: categoryId,
          ledgerId: ledgerId,
          note: Value(note),
          date: date.millisecondsSinceEpoch,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ));

        successCount++;
      } catch (e) {
        errors.add('第 ${i + 1} 行: $e');
        skipCount++;
      }
    }

    return ImportResult(
      successCount: successCount,
      skipCount: skipCount,
      errors: errors,
    );
  }

  Future<int> _getCategoryId(String type, String? categoryName) async {
    final categories = await db.getCategoriesByType(type);
    if (categoryName != null) {
      final match = categories.where(
          (c) => categoryName.contains(c.name) || c.name.contains(categoryName));
      if (match.isNotEmpty) return match.first.id;
    }
    // 默认归类为"其他"
    final other = categories.where((c) => c.name == '其他');
    if (other.isNotEmpty) return other.first.id;
    return categories.isNotEmpty ? categories.first.id : 1;
  }

  DateTime? _parseDate(String dateStr) {
    // 尝试多种日期格式
    final patterns = [
      RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})\s+\d{1,2}:\d{1,2}:\d{1,2}'),
      RegExp(r'(\d{4})/(\d{1,2})/(\d{1,2})\s+\d{1,2}:\d{1,2}:\d{1,2}'),
      RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})'),
      RegExp(r'(\d{4})/(\d{1,2})/(\d{1,2})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(dateStr);
      if (match != null) {
        final year = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final day = int.parse(match.group(3)!);
        return DateTime(year, month, day);
      }
    }
    return null;
  }
}
```

- [ ] **Step 2: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 3: 提交**

```bash
git add lib/services/csv_import_service.dart
git commit -m "feat: add CSV import service for Alipay and WeChat"
```

---

## Task 10: CSV 导入 UI 集成

**文件:**
- Create: `lib/screens/csv_import_screen.dart`
- Modify: `lib/screens/home_screen.dart` (添加导入入口)

- [ ] **Step 1: 写 csv_import_screen.dart**

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../database/app_database.dart';
import '../providers/record_provider.dart';
import '../services/csv_import_service.dart';

class CsvImportScreen extends StatefulWidget {
  const CsvImportScreen({super.key});

  @override
  State<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends State<CsvImportScreen> {
  String? _source;
  bool _importing = false;
  ImportResult? _result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('导入账单')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '选择账单来源',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSourceCard(
              '支付宝',
              '支持支付宝导出的 CSV 账单',
              Icons.payment,
              Colors.blue,
              'alipay',
            ),
            const SizedBox(height: 12),
            _buildSourceCard(
              '微信支付',
              '支持微信导出的 CSV 账单',
              Icons.chat_bubble,
              Colors.green,
              'wechat',
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _source == null || _importing ? null : _pickAndImport,
              icon: _importing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.file_upload),
              label: Text(_importing ? '导入中...' : '选择文件并导入'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
            if (_result != null) ...[
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('导入结果',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('成功导入: ${_result!.successCount} 条',
                          style: const TextStyle(color: Colors.green)),
                      Text('跳过: ${_result!.skipCount} 条',
                          style: const TextStyle(color: Colors.orange)),
                      if (_result!.errors.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text('错误详情:',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        ..._result!.errors.take(10).map(
                            (e) => Text(e, style: const TextStyle(fontSize: 12))),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSourceCard(
      String title, String subtitle, IconData icon, Color color, String source) {
    final isSelected = _source == source;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: color, width: 2)
            : BorderSide.none,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: isSelected
            ? Icon(Icons.check_circle, color: color)
            : null,
        onTap: () => setState(() => _source = source),
      ),
    );
  }

  Future<void> _pickAndImport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result == null || result.files.single.path == null) return;

    setState(() {
      _importing = true;
      _result = null;
    });

    try {
      final file = File(result.files.single.path!);
      final provider = context.read<RecordProvider>();
      final db = context.read<AppDatabase>();
      final importService = CsvImportService(db);

      ImportResult importResult;
      if (_source == 'alipay') {
        importResult = await importService.importAlipay(file, provider.currentLedgerId);
      } else {
        importResult = await importService.importWechat(file, provider.currentLedgerId);
      }

      setState(() {
        _result = importResult;
        _importing = false;
      });

      await provider.loadRecords();
    } catch (e) {
      setState(() {
        _result = ImportResult(
          successCount: 0,
          skipCount: 0,
          errors: ['导入失败: $e'],
        );
        _importing = false;
      });
    }
  }
}
```

- [ ] **Step 2: 在 home_screen.dart 的 AppBar 添加导入入口**

在 HomeScreen 的 AppBar actions 中，在日历按钮前面添加导入按钮：

```dart
actions: [
  IconButton(
    icon: const Icon(Icons.file_upload),
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CsvImportScreen()),
      );
    },
  ),
  IconButton(
    icon: const Icon(Icons.calendar_today),
    onPressed: () => _showMonthPicker(context),
  ),
],
```

并添加 import：
```dart
import '../screens/csv_import_screen.dart';
```

- [ ] **Step 3: 编译检查**

```bash
flutter analyze
```

- [ ] **Step 4: 提交**

```bash
git add lib/screens/csv_import_screen.dart lib/screens/home_screen.dart
git commit -m "feat: add CSV import UI with Alipay and WeChat support"
```

---

## Task 11: 全局数据刷新联动与收尾

**文件:**
- Modify: `lib/screens/home_screen.dart` (添加 Provider 联动)
- Modify: `lib/screens/add_record_screen.dart` (保存后刷新统计)
- Modify: `lib/screens/budget_screen.dart` (Provider 联动)
- Modify: `lib/app.dart` (确保路由和 Provider 正确)

- [ ] **Step 1: 确保所有 Provider 正确注入**

检查 main.dart 中 MultiProvider 的 providers 列表，确保 4 个 Provider 都已注册。

- [ ] **Step 2: 确保 ledger 切换时联动刷新**

在 LedgerScreen 的 onTap 中已调用了 RecordProvider.setLedger 和 StatisticsProvider.setLedger，确保 BudgetProvider 也联动：

在 ledger_screen.dart 的 onTap 中添加：
```dart
context.read<BudgetProvider>().setLedger(ledger.id);
```

并添加 import：
```dart
import '../providers/budget_provider.dart';
```

- [ ] **Step 3: 确保添加记录后刷新统计**

在 AddRecordScreen 的 _saveRecord 方法中，保存成功后刷新统计数据：

```dart
provider.addRecord(entry).then((_) {
  context.read<StatisticsProvider>().loadStatistics();
  context.read<BudgetProvider>().loadBudgets();
  Navigator.pop(context);
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('记录已保存')));
});
```

并添加 import：
```dart
import '../providers/statistics_provider.dart';
import '../providers/budget_provider.dart';
```

- [ ] **Step 4: 最终编译检查**

```bash
flutter analyze
flutter build apk --debug
```

- [ ] **Step 5: 最终提交**

```bash
git add -A
git commit -m "feat: complete all features with cross-provider data sync"
```

---

## 自检清单

- [ ] 所有 Drift 表定义完整（4 张表）
- [ ] 所有 Provider 包含数据加载和变更通知
- [ ] 首页显示按日期分组的记录列表
- [ ] 添加记录页面支持收入/支出、分类选择、日期选择
- [ ] 统计页面包含饼图、柱状图、分类排行
- [ ] 预算管理支持总预算和分类预算
- [ ] 账本管理支持 CRUD 和切换
- [ ] CSV 导入支持支付宝和微信格式
- [ ] 所有 Provider 联动正确（切换账本、添加记录后刷新）
- [ ] 无编译错误和警告
