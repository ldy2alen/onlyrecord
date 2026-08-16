import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/app.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/providers/budget_provider.dart';
import 'package:onlyrecord/providers/category_provider.dart';
import 'package:onlyrecord/providers/ledger_provider.dart';
import 'package:onlyrecord/providers/record_provider.dart';
import 'package:onlyrecord/providers/statistics_provider.dart';
import 'package:onlyrecord/screens/settings_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('设置页显示版本号与备份/导出入口', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(versionText: '1.0.0'),
    ));

    expect(find.text('设置'), findsOneWidget);
    expect(find.text('版本 1.0.0'), findsOneWidget);
    expect(find.text('备份与恢复'), findsOneWidget);
    expect(find.text('导出 CSV'), findsOneWidget);
  });

  testWidgets('MainScreen 设置 tab 渲染设置页', (tester) async {
    // MainScreen 需要 Provider（AppDatabase 等）。用真实内存库构建。
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    // BudgetScreen.didChangeDependencies 会在首次构建期同步调用 loadBudgets()
    // → notifyListeners → 触发"setState()/markNeedsBuild() called during build"
    // 断言（既有问题，与本任务无关）。测试用静默子类规避，不影响 tab 断言。
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppDatabase>.value(value: db),
          ChangeNotifierProvider(create: (_) => LedgerProvider(db)),
          ChangeNotifierProvider(create: (_) => CategoryProvider(db)),
          ChangeNotifierProxyProvider<LedgerProvider, RecordProvider>(
            create: (_) => RecordProvider(db),
            update: (_, ledger, prev) => prev!..updateLedger(ledger.currentLedger),
          ),
          ChangeNotifierProxyProvider<LedgerProvider, BudgetProvider>(
            create: (_) => _QuietBudgetProvider(db),
            update: (_, ledger, prev) => prev!..updateLedger(ledger.currentLedger),
          ),
          ChangeNotifierProxyProvider<LedgerProvider, StatisticsProvider>(
            create: (_) => StatisticsProvider(db),
            update: (_, ledger, prev) => prev!..updateLedger(ledger.currentLedger),
          ),
        ],
        child: const MaterialApp(home: MainScreen()),
      ),
    );

    // 底部导航包含「设置」tab
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('设置'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('备份与恢复'), findsOneWidget);
    expect(find.text('导出 CSV'), findsOneWidget);
  });
}

/// 预算入口测试专用：静默 loadBudgets，避免首次构建期同步 notifyListeners
/// 触发"setState()/markNeedsBuild() called during build"断言
/// （BudgetScreen.didChangeDependencies 的既有问题，与本任务无关）。
class _QuietBudgetProvider extends BudgetProvider {
  _QuietBudgetProvider(super.db);

  @override
  Future<void> loadBudgets() async {}
}
