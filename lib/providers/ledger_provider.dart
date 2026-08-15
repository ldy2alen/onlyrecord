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
