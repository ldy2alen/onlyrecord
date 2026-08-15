import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'database/app_database.dart';
import 'providers/record_provider.dart';
import 'providers/ledger_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/statistics_provider.dart';
import 'providers/category_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();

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
      child: const OnlyRecordApp(),
    ),
  );
}
