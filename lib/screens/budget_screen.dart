import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import '../database/app_database.dart';
import '../providers/budget_provider.dart';
import '../providers/category_provider.dart';
import '../providers/statistics_provider.dart';
import '../providers/record_provider.dart';
import '../widgets/app_card.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      context.read<BudgetProvider>().loadBudgets();
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = context.watch<BudgetProvider>();
    final statsProvider = context.watch<StatisticsProvider>();
    final categoryMap = context.watch<CategoryProvider>().categoryMap;
    final totalBudget = budgetProvider.totalBudget;
    final categoryBudgets = budgetProvider.categoryBudgets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('预算管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 22),
            tooltip: '添加预算',
            onPressed: () => _showAddBudgetDialog(context, categoryMap),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined, size: 22),
            tooltip: '选择月份',
            onPressed: () => _showMonthPicker(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          children: [
            if (totalBudget != null)
              _buildTotalBudgetCard(
                budget: totalBudget.amount,
                spent: statsProvider.totalExpense,
              )
            else
              _buildSetupPrompt(categoryMap, isTotal: true),
            const SizedBox(height: AppSpacing.s20),
            if (categoryBudgets.isNotEmpty) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('分类预算',
                    style: AppTextStyles.titleMedium),
              ),
              const SizedBox(height: AppSpacing.s12),
              ...categoryBudgets.map((budget) {
                final spent =
                    statsProvider.expenseByCategory[budget.categoryId] ?? 0;
                final category = categoryMap[budget.categoryId];
                final color = category != null
                    ? Color(int.parse(category.color.substring(1), radix: 16) +
                        0xFF000000)
                    : Colors.grey;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildCategoryBudgetCard(
                    title: category?.name ?? '未分类',
                    budget: budget.amount,
                    spent: spent,
                    color: color,
                    icon: AppIcons.getIcon(category?.icon ?? 'more_horiz'),
                  ),
                );
              }),
            ],
            if (totalBudget == null && categoryBudgets.isEmpty)
              _buildEmptyState(categoryMap),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalBudgetCard({
    required double budget,
    required double spent,
  }) {
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = spent > budget && budget > 0;
    final remaining = budget - spent;
    final progressColor = isOverBudget ? AppColors.expense : AppColors.primary;

    return AppCard(
      tier: AppCardTier.elevated,
      child: Row(
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 90,
                  height: 90,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 8,
                    backgroundColor: AppColors.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation(progressColor),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(progress * 100).toInt()}%',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: progressColor)),
                    Text('已使用',
                        style: TextStyle(
                            fontSize: 10, color: Colors.grey[500])),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('月度预算',
                    style: TextStyle(
                        fontSize: 13, color: Colors.grey[500])),
                const SizedBox(height: 4),
                Text(Formatters.currency(budget),
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('已花',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500])),
                        Text(Formatters.currency(spent),
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(width: AppSpacing.s24),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('剩余',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500])),
                        Text(
                          Formatters.currency(remaining),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isOverBudget
                                ? AppColors.expense
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBudgetCard({
    required String title,
    required double budget,
    required double spent,
    required Color color,
    IconData? icon,
  }) {
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = spent > budget && budget > 0;
    final remaining = budget - spent;

    return AppCard(
      tier: AppCardTier.elevated,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Center(child: Icon(icon, color: color, size: 20)),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
                    Text(
                      '${Formatters.currency(spent)} / ${Formatters.currency(budget)}',
                      style: TextStyle(
                          fontSize: 12,
                          color: isOverBudget
                              ? AppColors.expense
                              : AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: isOverBudget ? AppColors.expense : color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isOverBudget
                          ? '超支 ${Formatters.currency(-remaining)}'
                          : '剩余 ${Formatters.currency(remaining)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isOverBudget
                            ? AppColors.expense
                            : AppColors.textSecondary,
                      ),
                    ),
                    Text('${(progress * 100).toInt()}%',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupPrompt(Map<int, Category> categoryMap, {bool isTotal = false}) {
    return GestureDetector(
      onTap: () => _showAddBudgetDialog(context, categoryMap, isTotal: true),
      child: AppCard(
        tier: AppCardTier.elevated,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_circle_outline_rounded,
                  color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('设置月度总预算',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text('开始管理你的每月开支',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(Map<int, Category> categoryMap) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.savings_rounded,
                size: 36, color: Colors.grey[400]),
          ),
          const SizedBox(height: 16),
          Text('还没有设置预算',
              style: TextStyle(fontSize: 16, color: Colors.grey[500])),
          const SizedBox(height: 8),
          Text('设定月度预算，轻松控制开支',
              style: TextStyle(fontSize: 13, color: Colors.grey[400])),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('设置预算'),
            onPressed: () => _showAddBudgetDialog(context, categoryMap, isTotal: true),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _showMonthPicker(BuildContext context) async {
    final budget = context.read<BudgetProvider>();
    final stats = context.read<StatisticsProvider>();
    final record = context.read<RecordProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(stats.selectedYear, stats.selectedMonth),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      final monthStr =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}';
      stats.setMonth(picked.year, picked.month);
      record.setMonth(picked.year, picked.month);
      budget.setMonth(monthStr);
    }
  }

  void _showAddBudgetDialog(BuildContext context, Map<int, Category> categoryMap, {bool isTotal = false}) {
    final amountController = TextEditingController();
    int? selectedCategoryId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Container(
          padding: const EdgeInsets.all(AppSpacing.s24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(isTotal ? '设置总预算' : '添加分类预算',
                  style: AppTextStyles.titleLarge),
              const SizedBox(height: AppSpacing.s20),
              if (!isTotal)
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: '选择分类',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12))),
                  ),
                  items: categoryMap.values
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
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12))),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final amount = double.tryParse(amountController.text);
                        if (amount == null || amount <= 0) return;
                        if (!isTotal && selectedCategoryId == null) return;

                        final budgetProvider = context.read<BudgetProvider>();
                        final entry = BudgetsCompanion.insert(
                          categoryId: Value(isTotal ? null : selectedCategoryId),
                          ledgerId: budgetProvider.currentLedgerId,
                          amount: amount,
                          month: budgetProvider.currentMonth,
                        );
                        budgetProvider.saveBudget(entry);
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('保存'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.of(ctx).viewInsets.bottom + 16),
            ],
          ),
        ),
      ),
    );
  }
}
