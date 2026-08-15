import 'package:flutter/foundation.dart';
import '../database/app_database.dart';

class RecordProvider extends ChangeNotifier {
  final AppDatabase _db;
  List<ExpenseRecord> _records = [];
  int _currentLedgerId = 1;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  bool _isLoading = false;

  double _totalIncome = 0;
  double _totalExpense = 0;
  Map<DateTime, List<ExpenseRecord>> _recordsByDate = {};

  RecordProvider(this._db) {
    loadRecords();
  }

  List<ExpenseRecord> get records => _records;
  int get currentLedgerId => _currentLedgerId;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get balance => _totalIncome - _totalExpense;
  Map<DateTime, List<ExpenseRecord>> get recordsByDate => _recordsByDate;

  void _updateCache() {
    _totalIncome = _records
        .where((r) => r.type == 'income')
        .fold(0.0, (s, r) => s + r.amount);
    _totalExpense = _records
        .where((r) => r.type == 'expense')
        .fold(0.0, (s, r) => s + r.amount);
    final map = <DateTime, List<ExpenseRecord>>{};
    for (final r in _records) {
      final d = DateTime.fromMillisecondsSinceEpoch(r.date);
      map.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(r);
    }
    _recordsByDate = map;
  }

  Future<void> loadRecords() async {
    _isLoading = true;
    notifyListeners();
    _records = await _db.getRecordsByMonth(
        _currentLedgerId, _selectedYear, _selectedMonth);
    _updateCache();
    _isLoading = false;
    notifyListeners();
  }

  /// Called by ChangeNotifierProxyProvider when LedgerProvider changes.
  void updateLedger(Ledger? ledger) {
    final newId = ledger?.id ?? 1;
    if (newId != _currentLedgerId) {
      _currentLedgerId = newId;
      loadRecords();
    }
  }

  void setLedger(int ledgerId) {
    if (ledgerId != _currentLedgerId) {
      _currentLedgerId = ledgerId;
      loadRecords();
    }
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

  Future<void> updateRecord(RecordsCompanion entry) async {
    await _db.updateRecord(entry);
    await loadRecords();
  }

  Future<void> deleteRecord(int id) async {
    await _db.deleteRecord(id);
    await loadRecords();
  }
}
