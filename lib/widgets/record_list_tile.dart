import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class RecordListTile extends StatelessWidget {
  final ExpenseRecord record;
  final Category? category;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const RecordListTile({
    super.key,
    required this.record,
    this.category,
    this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = record.type == 'expense';
    final color = isExpense ? AppColors.expense : AppColors.income;
    final prefix = isExpense ? '-' : '+';
    final iconData = AppIcons.getIcon(category?.icon ?? 'more_horiz');
    final categoryColor = Color(
      int.parse((category?.color ?? '#9E9E9E').substring(1), radix: 16) +
          0xFF000000,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      onLongPress: onDelete,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(iconData, color: categoryColor, size: 22),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category?.name ?? '未分类',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w500)),
                  if (record.note != null && record.note!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(record.note!,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
            ),
            Text(
              '$prefix${Formatters.currency(record.amount)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
