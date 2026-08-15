import 'package:flutter/foundation.dart';
import '../database/app_database.dart';

class BudgetProvider extends ChangeNotifier {
  final AppDatabase _db;
  List<Budget> _budgets = [];
  int _currentLedgerId = 1;
  bool _isLoading = false;
  String _currentMonth =
      '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';

  BudgetProvider(this._db) {
    loadBudgets();
  }

  List<Budget> get budgets => _budgets;
  String get currentMonth => _currentMonth;
  int get currentLedgerId => _currentLedgerId;
  bool get isLoading => _isLoading;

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
    if (ledgerId != _currentLedgerId) {
      _currentLedgerId = ledgerId;
      loadBudgets();
    }
  }

  /// Called by ChangeNotifierProxyProvider when LedgerProvider changes.
  void updateLedger(Ledger? ledger) {
    final newId = ledger?.id ?? 1;
    if (newId != _currentLedgerId) {
      _currentLedgerId = newId;
      loadBudgets();
    }
  }

  Future<void> loadBudgets() async {
    _isLoading = true;
    notifyListeners();
    _budgets = await _db.getBudgetsByMonth(_currentLedgerId, _currentMonth);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> saveBudget(BudgetsCompanion entry) async {
    await _db.upsertBudget(entry);
    await loadBudgets();
  }
}
