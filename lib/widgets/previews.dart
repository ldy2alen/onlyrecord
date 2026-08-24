import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../utils/constants.dart';
import 'app_card.dart';
import 'bar_chart_widget.dart';
import 'pie_chart_widget.dart';
import 'record_list_tile.dart';

/// Flutter Preview 预览包装组件。
/// 这些组件仅为 VS Code 的 Flutter Preview 扩展服务：自带示例数据、
/// 不依赖 Provider，因此可脱离 main() 单独渲染，便于快速预览真实记账界面。
/// 每个类上方都有 `// preview` 标记，编辑器里会出现预览按钮。
///
/// 说明：正式页面（HomeScreen 等）依赖 Provider，无法被该扩展直接预览，
/// 所以这里用带示例数据的包装来展示同款组件。

ThemeData _previewTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.background,
  );
}

Widget _previewApp(Widget child) {
  return MaterialApp(
    title: 'OnlyRecord Preview',
    debugShowCheckedModeBanner: false,
    theme: _previewTheme(),
    home: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: child),
    ),
  );
}

// preview
class AppCardPreview extends StatelessWidget {
  const AppCardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return _previewApp(
      SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('三种卡片层级', style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.s12),
            AppCard(
              tier: AppCardTier.prominent,
              child: const Text('本月支出 ¥2,480.50',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: AppSpacing.s12),
            AppCard(
              tier: AppCardTier.elevated,
              child: const Text('这是一个 elevated 卡片',
                  style: AppTextStyles.bodyLarge),
            ),
            const SizedBox(height: AppSpacing.s12),
            AppCard(
              tier: AppCardTier.flat,
              child: const Text('这是一个 flat 卡片',
                  style: AppTextStyles.bodyLarge),
            ),
          ],
        ),
      ),
    );
  }
}
// preview
class RecordListPreview extends StatelessWidget {
  const RecordListPreview({super.key});

  static final Category _food =
      Category(id: 1, name: '餐饮', icon: 'restaurant', color: '#FF9800', type: 'expense');
  static final Category _transport =
      Category(id: 2, name: '交通', icon: 'directions_car', color: '#2196F3', type: 'expense');
  static final Category _income =
      Category(id: 3, name: '工资', icon: 'work', color: '#4CAF50', type: 'income');

  static final Map<int, Category> _categories = {
    1: _food,
    2: _transport,
    3: _income,
  };

  static List<ExpenseRecord> _sampleRecords() {
    final now = DateTime.now();
    final ms = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return [
      ExpenseRecord(
          id: 1,
          amount: 32.5,
          type: 'expense',
          categoryId: 1,
          ledgerId: 1,
          note: '公司楼下午餐',
          date: ms,
          createdAt: ms),
      ExpenseRecord(
          id: 2,
          amount: 6.0,
          type: 'expense',
          categoryId: 2,
          ledgerId: 1,
          note: '地铁',
          date: ms - 86400000,
          createdAt: ms - 86400000),
      ExpenseRecord(
          id: 3,
          amount: 128.0,
          type: 'expense',
          categoryId: 1,
          ledgerId: 1,
          note: '和朋友聚餐',
          date: ms - 2 * 86400000,
          createdAt: ms - 2 * 86400000),
      ExpenseRecord(
          id: 4,
          amount: 8800.0,
          type: 'income',
          categoryId: 3,
          ledgerId: 1,
          date: ms,
          createdAt: ms),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return _previewApp(
      AppCard(
        margin: const EdgeInsets.all(AppSpacing.s16),
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final record in _sampleRecords())
              RecordListTile(
                record: record,
                category: _categories[record.categoryId],
              ),
          ],
        ),
      ),
    );
  }
}
// preview
class PieChartPreview extends StatelessWidget {
  const PieChartPreview({super.key});

  @override
  Widget build(BuildContext context) {
    const categories = {
      1: Category(id: 1, name: '餐饮', icon: 'restaurant', color: '#FF9800', type: 'expense'),
      2: Category(id: 2, name: '交通', icon: 'directions_car', color: '#2196F3', type: 'expense'),
      4: Category(id: 4, name: '购物', icon: 'shopping_cart', color: '#E91E63', type: 'expense'),
      5: Category(id: 5, name: '娱乐', icon: 'sports_esports', color: '#9C27B0', type: 'expense'),
    };
    const data = {1: 320.0, 2: 150.0, 4: 240.0, 5: 90.0};

    return _previewApp(
      SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: AppCard(
          child: PieChartWidget(
            data: data,
            categoryMap: categories,
            total: 800.0,
          ),
        ),
      ),
    );
  }
}

// preview
class BarChartPreview extends StatelessWidget {
  const BarChartPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final data = <int, double>{};
    const amounts = <double>[12.0, 25.0, 0, 18.0, 42.0, 30.0, 8.0, 55.0, 20.0, 33.0, 0, 26.0];
    for (int i = 0; i < amounts.length; i++) {
      final ts = DateTime(now.year, now.month, i + 1).millisecondsSinceEpoch;
      data[ts] = amounts[i];
    }

    return _previewApp(
      SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: AppCard(
          child: BarChartWidget(
            dailyData: data,
            year: now.year,
            month: now.month,
          ),
        ),
      ),
    );
  }
}