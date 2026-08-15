import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import '../providers/record_provider.dart';
import '../providers/statistics_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/category_provider.dart';
import 'category_selector.dart';
import 'add_category_dialog.dart';
import '../database/app_database.dart';
import '../utils/constants.dart';

class AddRecordSheet extends StatefulWidget {
  final ExpenseRecord? existingRecord;

  const AddRecordSheet({super.key, this.existingRecord});

  @override
  State<AddRecordSheet> createState() => _AddRecordSheetState();
}

class _AddRecordSheetState extends State<AddRecordSheet> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _isExpense = true;
  int? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();

  bool get _isEditing => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    if (widget.existingRecord != null) {
      final r = widget.existingRecord!;
      _isExpense = r.type == 'expense';
      _amountController.text = r.amount.toStringAsFixed(2);
      _noteController.text = r.note ?? '';
      _selectedDate = DateTime.fromMillisecondsSinceEpoch(r.date);
      _selectedCategoryId = r.categoryId;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<Category> _currentCategories(CategoryProvider cp) =>
      _isExpense ? cp.expenseCategories : cp.incomeCategories;

  Future<void> _addCustomCategory() async {
    final type = _isExpense ? 'expense' : 'income';
    await showDialog<int>(
      context: context,
      builder: (_) => AddCategoryDialog(type: type),
    );
    // CategoryProvider auto-reloads via AddCategoryDialog → db.insertCategory → loadCategories
  }

  void _save() {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入金额')),
      );
      return;
    }
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择分类')),
      );
      return;
    }

    final provider = context.read<RecordProvider>();
    final noteVal = _noteController.text.trim();

    if (_isEditing) {
      final entry = RecordsCompanion(
        id: Value(widget.existingRecord!.id),
        amount: Value(amount),
        type: Value(_isExpense ? 'expense' : 'income'),
        categoryId: Value(_selectedCategoryId!),
        ledgerId: Value(provider.currentLedgerId),
        note: Value(noteVal.isEmpty ? null : noteVal),
        date: Value(_selectedDate.millisecondsSinceEpoch),
        createdAt: Value(widget.existingRecord!.createdAt),
      );
      provider.updateRecord(entry).then((_) {
        if (!context.mounted) return;
        context.read<StatisticsProvider>().loadStatistics();
        context.read<BudgetProvider>().loadBudgets();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('记录已更新')),
        );
      }).catchError((e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('更新失败: $e')),
        );
      });
    } else {
      final entry = RecordsCompanion.insert(
        amount: amount,
        type: _isExpense ? 'expense' : 'income',
        categoryId: _selectedCategoryId!,
        ledgerId: provider.currentLedgerId,
        note: Value(noteVal.isEmpty ? null : noteVal),
        date: _selectedDate.millisecondsSinceEpoch,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      provider.addRecord(entry).then((_) {
        if (!context.mounted) return;
        context.read<StatisticsProvider>().loadStatistics();
        context.read<BudgetProvider>().loadBudgets();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('记录已保存')),
        );
      }).catchError((e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<CategoryProvider>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    // Set default category on first build if not editing
    if (_selectedCategoryId == null) {
      final list = _currentCategories(cp);
      if (list.isNotEmpty) _selectedCategoryId = list.first.id;
    }
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                Text(_isEditing ? '编辑记录' : '记一笔',
                    style: AppTextStyles.titleLarge),
                const Spacer(),
                _buildTypeToggle(),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Scrollable content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAmountInput(),
                  const SizedBox(height: 20),
                  const Text('选择分类',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  CategorySelector(
                    categories: _currentCategories(cp),
                    selectedCategoryId: _selectedCategoryId,
                    onSelected: (id) =>
                        setState(() => _selectedCategoryId = id),
                    onAddCategory: _addCustomCategory,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: _noteController,
                            maxLength: 50,
                            decoration: const InputDecoration(
                              hintText: '添加备注',
                              counterText: '',
                              prefixIcon: Icon(Icons.edit_note_rounded,
                                  size: 20, color: AppColors.textSecondary),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.all(12),
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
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
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.calendar_today_rounded,
                                  size: 16, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Text(
                                _isToday(_selectedDate)
                                    ? '今天'
                                    : '${_selectedDate.month}/${_selectedDate.day}',
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isExpense
                            ? AppColors.expense
                            : AppColors.income,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(_isEditing ? '更新' : '保存',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  SizedBox(height: bottomInset > 0 ? bottomInset + 16 : 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  Widget _buildTypeToggle() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleChip(
              '支出', _isExpense, AppColors.expense, AppColors.expenseLight),
          _toggleChip(
              '收入', !_isExpense, AppColors.income, AppColors.incomeLight),
        ],
      ),
    );
  }

  Widget _toggleChip(
      String label, bool active, Color activeColor, Color bgColor) {
    return GestureDetector(
      onTap: () {
        if ((_isExpense && label == '收入') ||
            (!_isExpense && label == '支出')) {
          setState(() {
            _isExpense = !_isExpense;
            _selectedCategoryId = null;
            // default will be set in build() via _currentCategories(cp)
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w600 : FontWeight.normal,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildAmountInput() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('¥',
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                  color: Colors.grey[400])),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: !_isEditing,
              style: AppTextStyles.displayLarge,
              decoration: const InputDecoration(
                hintText: '0.00',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
