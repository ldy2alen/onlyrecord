import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'database/app_database.dart';
import 'providers/record_provider.dart';
import 'providers/ledger_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/statistics_provider.dart';
import 'providers/category_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();

  // 从平台读取版本号；Web/桌面等场景异常时兜底默认值，不影响启动。
  PackageInfo info;
  try {
    info = await PackageInfo.fromPlatform();
  } catch (_) {
    info = PackageInfo(
        appName: 'OnlyRecord',
        packageName: '',
        version: '1.0.0',
        buildNumber: '1');
  }

  runApp(
    MultiProvider(
      providers: [
        Provider<AppDatabase>(
          create: (_) => database,
          dispose: (_, db) => db.close(),
        ),
        ChangeNotifierProvider(create: (_) => LedgerProvider(database)),
        ChangeNotifierProvider(create: (_) => CategoryProvider(database)),
        ChangeNotifierProxyProvider<LedgerProvider, RecordProvider>(
          create: (_) => RecordProvider(database),
          update: (_, ledger, prev) =>
              prev!..updateLedger(ledger.currentLedger),
        ),
        ChangeNotifierProxyProvider<LedgerProvider, BudgetProvider>(
          create: (_) => BudgetProvider(database),
          update: (_, ledger, prev) =>
              prev!..updateLedger(ledger.currentLedger),
        ),
        ChangeNotifierProxyProvider<LedgerProvider, StatisticsProvider>(
          create: (_) => StatisticsProvider(database),
          update: (_, ledger, prev) =>
              prev!..updateLedger(ledger.currentLedger),
        ),
      ],
      child: OnlyRecordApp(appVersion: info.version),
    ),
  );
}
