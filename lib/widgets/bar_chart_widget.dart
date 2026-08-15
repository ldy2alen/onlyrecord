import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/constants.dart';

class BarChartWidget extends StatelessWidget {
  final Map<int, double> dailyData;
  final int year;
  final int month;
  final Color color;

  const BarChartWidget({
    super.key,
    required this.dailyData,
    required this.year,
    required this.month,
    this.color = AppColors.expense,
  });

  @override
  Widget build(BuildContext context) {
    if (dailyData.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
            child: Text('暂无数据', style: TextStyle(color: Colors.grey[400]))),
      );
    }

    final daysInMonth = DateTime(year, month + 1, 0).day;
    final maxAmount = dailyData.values.fold(0.0, (a, b) => a > b ? a : b);
    final barGroups = <BarChartGroupData>[];

    for (int day = 1; day <= daysInMonth; day++) {
      final timestamp = DateTime(year, month, day).millisecondsSinceEpoch;
      final amount = dailyData[timestamp] ?? 0;
      barGroups.add(
        BarChartGroupData(x: day, barRods: [
          BarChartRodData(
            toY: amount,
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.6)],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            width: amount > 0 ? 12 : 4,
            borderRadius: amount > 0 ? BorderRadius.circular(6) : null,
            color: amount > 0 ? null : AppColors.surfaceVariant,
          ),
        ]),
      );
    }

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxAmount * 1.2,
          barGroups: barGroups,
          titlesData: FlTitlesData(
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 5,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('${value.toInt()}',
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textSecondary)),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '¥${rod.toY.toStringAsFixed(2)}',
                  const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
