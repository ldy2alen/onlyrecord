import 'package:flutter/foundation.dart' hide Category;
import '../database/app_database.dart';

class CategoryProvider extends ChangeNotifier {
  final AppDatabase _db;
  Map<int, Category> _categoryMap = {};
  List<Category> _expenseCategories = [];
  List<Category> _incomeCategories = [];

  CategoryProvider(this._db) {
    loadCategories();
  }

  Map<int, Category> get categoryMap => _categoryMap;
  List<Category> get expenseCategories => _expenseCategories;
  List<Category> get incomeCategories => _incomeCategories;

  Future<void> loadCategories() async {
    final all = await _db.select(_db.categories).get();
    _categoryMap = {for (final c in all) c.id: c};
    _expenseCategories = all.where((c) => c.type == 'expense').toList();
    _incomeCategories = all.where((c) => c.type == 'income').toList();
    notifyListeners();
  }

  Future<void> addCategory(CategoriesCompanion entry) async {
    await _db.insertCategory(entry);
    await loadCategories();
  }

  Future<void> deleteCategory(int id) async {
    await _db.deleteCategory(id);
    await loadCategories();
  }
}
