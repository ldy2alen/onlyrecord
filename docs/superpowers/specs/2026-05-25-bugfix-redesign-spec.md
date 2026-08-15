# Bugfix + UI Redesign Spec

## Bug 修复清单

| # | 严重性 | 问题 | 修复方案 |
|---|--------|------|---------|
| 1 | Critical | getDailyTotals 按时间戳分组而非日期，柱状图永远为空 | 按 `CAST(date/86400000 AS INTEGER)` 分组，返回 Map<day, amount> |
| 2 | Medium | 饼图 total=0 时显示 NaN% | 加 isNaN/isInfinite 检查 |
| 3 | Medium | 柱状图颜色硬编码为支出色 | 添加 color 参数 |
| 4 | Medium | BudgetProvider 构造函数不调 loadBudgets() | 添加 loadBudgets() |
| 5 | Medium | 首页月份选择器不更新 BudgetProvider | 添加 BudgetProvider.setMonth() |
| 6 | Low-Med | 账本增删改不 await，错误静默吞掉 | await + try-catch + 错误提示 |
| 7 | Low | _loadCategories 在 didChangeDependencies 中重复执行 | 改为 initState + guard flag |
| 8 | Low | AddRecordScreen 在 initState 调 context.read | 改为 didChangeDependencies |
| 9 | Low | _getIconData 复制 3 次 | 提取到 utils/constants.dart |
| 10 | Low | 统计排行用通用 Icons.category | 改用分类实际图标 |

## UI 重设计

- 统一图标映射到常量文件
- 改进配色方案（更柔和的主色调）
- 改进卡片圆角、阴影、间距
- 底部导航栏使用 NavigationBar（Material 3）
- 改进图表样式
