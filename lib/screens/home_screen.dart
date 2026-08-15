import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../providers/record_provider.dart';
import '../providers/ledger_provider.dart';
import '../providers/statistics_provider.dart';
import '../providers/budget_provider.dart';
import '../widgets/record_list_tile.dart';
import '../widgets/app_card.dart';
import '../widgets/add_record_sheet.dart';
import '../providers/category_provider.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import 'csv_import_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recordProvider = context.watch<RecordProvider>();
    final ledgerProvider = context.watch<LedgerProvider>();
    final categoryMap = context.watch<CategoryProvider>().categoryMap;
    final records = recordProvider.records;
    final recordsByDate = recordProvider.recordsByDate;
    final sortedDates = recordsByDate.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: Text(ledgerProvider.currentLedger?.name ?? 'OnlyRecord'),
        actions: [
          if (!kIsWeb)
            IconButton(
              icon: const Icon(Icons.file_upload_outlined, size: 22),
              tooltip: '导入CSV',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CsvImportScreen()),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined, size: 22),
            tooltip: '选择月份',
            onPressed: () => _showMonthPicker(context),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryCard(recordProvider),
          Expanded(
            child: records.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16),
                    itemCount: sortedDates.length,
                    itemBuilder: (context, index) {
                      final date = sortedDates[index];
                      final dayRecords = recordsByDate[date]!;
                      final dayExpense = dayRecords
                          .where((r) => r.type == 'expense')
                          .fold(0.0, (s, r) => s + r.amount);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDateHeader(date, dayExpense),
                          const SizedBox(height: 4),
                          AppCard(
                            tier: AppCardTier.elevated,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children: dayRecords.asMap().entries.map((e) {
                                final isLast = e.key == dayRecords.length - 1;
                                return Column(
                                  children: [
                                    Dismissible(
                                      key: ValueKey(e.value.id),
                                      direction: DismissDirection.endToStart,
                                      confirmDismiss: (_) =>
                                          _confirmDelete(context, e.value.id),
                                      onDismissed: (_) =>
                                          _deleteRecord(context, e.value.id),
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding:
                                            const EdgeInsets.only(right: 24),
                                        decoration: BoxDecoration(
                                          color: AppColors.expense,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Colors.white),
                                      ),
                                      child: RecordListTile(
                                        record: e.value,
                                        category: categoryMap[
                                            e.value.categoryId],
                                        onTap: () => showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          useSafeArea: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (_) => AddRecordSheet(existingRecord: e.value),
                                        ),
                                      ),
                                    ),
                                    if (!isLast)
                                      const Divider(
                                          indent: 52,
                                          height: 1,
                                          color: AppColors.divider),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateHeader(DateTime date, double dayExpense) {
    final weekday = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final w = weekday[date.weekday - 1];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${date.month}月${date.day}日 $w',
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textSecondary),
          ),
          Text('支出 ${Formatters.currency(dayExpense)}',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(RecordProvider provider) {
    return AppCard(
      tier: AppCardTier.prominent,
      margin: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('本月结余',
                  style: TextStyle(
                      fontSize: 13, color: Colors.white.withValues(alpha: 0.8))),
              const Spacer(),
              Text(
                  '${provider.selectedYear}年${provider.selectedMonth}月',
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.7))),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.currency(provider.balance),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildSummaryItem(
                  Icons.arrow_downward_rounded, '支出', provider.totalExpense),
              const SizedBox(width: AppSpacing.s32),
              _buildSummaryItem(
                  Icons.arrow_upward_rounded, '收入', provider.totalIncome),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(IconData icon, String label, double amount) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.7))),
            const SizedBox(height: 2),
            Text(Formatters.currency(amount),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.receipt_long_rounded,
                size: 36, color: Colors.grey[400]),
          ),
          const SizedBox(height: 16),
          Text('暂无记录',
              style: TextStyle(fontSize: 16, color: Colors.grey[500])),
          const SizedBox(height: 8),
          Text('点击下方 + 开始记账',
              style: TextStyle(fontSize: 13, color: Colors.grey[400])),
        ],
      ),
    );
  }

  void _showMonthPicker(BuildContext context) async {
    final provider = context.read<RecordProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(provider.selectedYear, provider.selectedMonth),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      provider.setMonth(picked.year, picked.month);
      context.read<StatisticsProvider>().setMonth(picked.year, picked.month);
      final monthStr =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}';
      context.read<BudgetProvider>().setMonth(monthStr);
    }
  }

  Future<bool?> _confirmDelete(BuildContext context, int id) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('确认删除'),
        content: const Text('确定要删除这条记录吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('删除', style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
  }

  void _deleteRecord(BuildContext context, int id) {
    context.read<RecordProvider>().deleteRecord(id).then((_) {
      if (!context.mounted) return;
      context.read<StatisticsProvider>().loadStatistics();
      context.read<BudgetProvider>().loadBudgets();
    }).catchError((e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('删除失败: $e')));
    });
  }
}
