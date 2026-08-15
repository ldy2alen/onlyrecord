import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/app_database.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

class PieChartWidget extends StatelessWidget {
  final Map<int, double> data;
  final Map<int, Category> categoryMap;
  final double total;

  const PieChartWidget({
    super.key,
    required this.data,
    required this.categoryMap,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
            child: Text('暂无数据', style: TextStyle(color: Colors.grey[400]))),
      );
    }

    final sections = data.entries.map((entry) {
      final category = categoryMap[entry.key];
      final color = category != null
          ? Color(
              int.parse(category.color.substring(1), radix: 16) + 0xFF000000)
          : Colors.grey;
      final rawPercentage = total > 0 ? (entry.value / total * 100) : 0.0;
      final percentage =
          rawPercentage.isNaN || rawPercentage.isInfinite ? 0.0 : rawPercentage;

      return PieChartSectionData(
        value: entry.value,
        color: color,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 70,
        titleStyle: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections,
                  sectionsSpace: 3,
                  centerSpaceRadius: 50,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('总计',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500])),
                  Text(Formatters.currency(total),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: data.entries.map((entry) {
            final category = categoryMap[entry.key];
            final color = category != null
                ? Color(int.parse(category.color.substring(1), radix: 16) +
                    0xFF000000)
                : Colors.grey;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Text(category?.name ?? '未分类',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
