import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/app_database.dart';
import '../providers/statistics_provider.dart';
import '../providers/record_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/category_provider.dart';
import '../widgets/pie_chart_widget.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/app_card.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool get _isExpense => _tabController.index == 0;

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatisticsProvider>();
    final categoryMap = context.watch<CategoryProvider>().categoryMap;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${stats.selectedYear}年${stats.selectedMonth.toString().padLeft(2, '0')}月统计'),
        actions: [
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
            // Overview card
            _buildOverviewCard(stats),
            const SizedBox(height: AppSpacing.s16),
            // Pie chart
            AppCard(
              tier: AppCardTier.elevated,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('分类占比',
                      style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 220,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        PieChartWidget(
                          data: stats.expenseByCategory,
                          categoryMap: categoryMap,
                          total: stats.totalExpense,
                        ),
                        PieChartWidget(
                          data: stats.incomeByCategory,
                          categoryMap: categoryMap,
                          total: stats.totalIncome,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            // Bar chart
            AppCard(
              tier: AppCardTier.elevated,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isExpense ? '每日支出趋势' : '每日收入趋势',
                      style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 200,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        BarChartWidget(
                          dailyData: stats.dailyExpense,
                          year: stats.selectedYear,
                          month: stats.selectedMonth,
                        ),
                        BarChartWidget(
                          dailyData: stats.dailyIncome,
                          year: stats.selectedYear,
                          month: stats.selectedMonth,
                          color: AppColors.income,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            // Ranking
            AppCard(
              tier: AppCardTier.elevated,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isExpense ? '支出排行' : '收入排行',
                      style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  _buildCategoryRanking(stats, categoryMap),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewCard(StatisticsProvider stats) {
    final balance = stats.totalIncome - stats.totalExpense;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryLight.withValues(alpha: 0.3),
            AppColors.surfaceVariant,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildOverviewItem(
            Icons.arrow_upward_rounded,
            '收入',
            stats.totalIncome,
            AppColors.income,
            AppColors.incomeLight,
          ),
          Container(width: 1, height: 36, color: AppColors.divider),
          _buildOverviewItem(
            Icons.arrow_downward_rounded,
            '支出',
            stats.totalExpense,
            AppColors.expense,
            AppColors.expenseLight,
          ),
          Container(width: 1, height: 36, color: AppColors.divider),
          _buildOverviewItem(
            balance >= 0
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            '结余',
            balance,
            balance >= 0 ? AppColors.income : AppColors.expense,
            balance >= 0 ? AppColors.incomeLight : AppColors.expenseLight,
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewItem(
      IconData icon, String label, double amount, Color color, Color bgColor) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 8),
        Text(label,
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(Formatters.currency(amount),
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildCategoryRanking(StatisticsProvider stats, Map<int, Category> categoryMap) {
    final data = _isExpense
        ? stats.expenseByCategory
        : stats.incomeByCategory;
    final total = _isExpense ? stats.totalExpense : stats.totalIncome;

    if (data.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('暂无数据', style: TextStyle(color: Colors.grey[400])),
        ),
      );
    }
    final sorted = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: sorted.asMap().entries.map((mapEntry) {
        final index = mapEntry.key;
        final entry = mapEntry.value;
        final category = categoryMap[entry.key];
        final color = category != null
            ? Color(
                int.parse(category.color.substring(1), radix: 16) + 0xFF000000)
            : Colors.grey;
        final percentage =
            total > 0 ? (entry.value / total * 100) : 0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: _buildRankBadge(index, color),
              ),
              const SizedBox(width: 10),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(
                      AppIcons.getIcon(category?.icon ?? 'more_horiz'),
                      color: color,
                      size: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(category?.name ?? '未分类',
                            style:
                                const TextStyle(fontWeight: FontWeight.w500)),
                        Text(Formatters.currency(entry.value),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: percentage / 100,
                              minHeight: 6,
                              backgroundColor: AppColors.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation(color),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${percentage.toStringAsFixed(1)}%',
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
      }).toList(),
    );
  }

  Widget _buildRankBadge(int index, Color color) {
    if (index < 3) {
      final badges = ['🥇', '🥈', '🥉'];
      return Center(
        child: Text(badges[index], style: const TextStyle(fontSize: 16)),
      );
    }
    return Center(
      child: Text(
        '${index + 1}',
        style: const TextStyle(
            fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
        textAlign: TextAlign.center,
      ),
    );
  }

  void _showMonthPicker(BuildContext context) async {
    final stats = context.read<StatisticsProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(stats.selectedYear, stats.selectedMonth),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      stats.setMonth(picked.year, picked.month);
      context.read<RecordProvider>().setMonth(picked.year, picked.month);
      final monthStr =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}';
      context.read<BudgetProvider>().setMonth(monthStr);
    }
  }
}
