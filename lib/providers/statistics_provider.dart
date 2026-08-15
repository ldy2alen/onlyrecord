import 'package:flutter/foundation.dart';
import '../database/app_database.dart';

class StatisticsProvider extends ChangeNotifier {
  final AppDatabase _db;
  int _currentLedgerId = 1;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  bool _isLoading = false;

  double _totalIncome = 0;
  double _totalExpense = 0;
  Map<int, double> _expenseByCategory = {};
  Map<int, double> _incomeByCategory = {};
  Map<int, double> _dailyExpense = {};
  Map<int, double> _dailyIncome = {};

  StatisticsProvider(this._db) {
    loadStatistics();
  }

  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  Map<int, double> get expenseByCategory => _expenseByCategory;
  Map<int, double> get incomeByCategory => _incomeByCategory;
  Map<int, double> get dailyExpense => _dailyExpense;
  Map<int, double> get dailyIncome => _dailyIncome;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;

  void setMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    loadStatistics();
  }

  void setLedger(int ledgerId) {
    if (ledgerId != _currentLedgerId) {
      _currentLedgerId = ledgerId;
      loadStatistics();
    }
  }

  /// Called by ChangeNotifierProxyProvider when LedgerProvider changes.
  void updateLedger(Ledger? ledger) {
    final newId = ledger?.id ?? 1;
    if (newId != _currentLedgerId) {
      _currentLedgerId = newId;
      loadStatistics();
    }
  }

  Future<void> loadStatistics() async {
    _isLoading = true;
    notifyListeners();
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
    _dailyIncome = await _db.getDailyTotals(
        _currentLedgerId, _selectedYear, _selectedMonth, 'income');
    _isLoading = false;
    notifyListeners();
  }
}
