# OnlyRecord - 轻量记账 App 设计文档

## 1. 项目概述

一款轻量级移动端记账 App，支持收支记录、统计图表、预算管理和多账本功能，数据纯本地存储，界面简约清爽。

## 2. 技术栈

- **框架：** Flutter (Dart)
- **数据库：** Drift (SQLite)
- **状态管理：** Provider
- **图表：** fl_chart
- **CSV 解析：** csv (Dart package)

## 3. 项目结构

```
lib/
├── main.dart
├── app.dart
├── models/
│   ├── record.dart
│   ├── category.dart
│   ├── budget.dart
│   └── ledger.dart
├── database/
│   ├── app_database.dart
│   └── app_database.g.dart
├── providers/
│   ├── record_provider.dart
│   ├── budget_provider.dart
│   ├── ledger_provider.dart
│   └── statistics_provider.dart
├── screens/
│   ├── home_screen.dart
│   ├── add_record_screen.dart
│   ├── statistics_screen.dart
│   ├── budget_screen.dart
│   └── ledger_screen.dart
├── widgets/
│   ├── record_list_tile.dart
│   ├── pie_chart.dart
│   ├── bar_chart.dart
│   └── category_selector.dart
├── services/
│   ├── csv_import_service.dart
│   └── statistics_service.dart
└── utils/
    ├── constants.dart
    └── formatters.dart
```

## 4. 数据模型

### 4.1 records（收支记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| amount | REAL | 金额（正数） |
| type | TEXT | "income" 或 "expense" |
| category_id | INTEGER FK | 关联 categories |
| ledger_id | INTEGER FK | 关联 ledgers |
| note | TEXT | 备注（可选） |
| date | INTEGER | 日期（Unix timestamp） |
| created_at | INTEGER | 创建时间 |

### 4.2 categories（分类）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| name | TEXT | 分类名称 |
| icon | TEXT | 图标代码 |
| color | TEXT | 颜色 hex 值 |
| type | TEXT | "income" 或 "expense" |

**预置支出分类：** 餐饮、交通、购物、娱乐、住房、医疗、教育、其他
**预置收入分类：** 工资、奖金、兼职、理财、红包、其他

### 4.3 budgets（预算）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| category_id | INTEGER FK | 关联 categories（null 表示总预算） |
| ledger_id | INTEGER FK | 关联 ledgers |
| amount | REAL | 预算金额 |
| month | TEXT | 月份，格式 "YYYY-MM" |

### 4.4 ledgers（账本）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | INTEGER PK | 自增主键 |
| name | TEXT | 账本名称 |
| icon | TEXT | 图标代码 |
| created_at | INTEGER | 创建时间 |
| is_default | BOOLEAN | 是否默认账本 |

## 5. 页面设计

### 5.1 底部导航栏

4 个 Tab：首页、统计、预算、账本

### 5.2 首页 (HomeScreen)

- 顶部：当前账本名称 + 月份选择器
- 卡片区：本月收入 / 支出 / 结余 三栏数据
- 记录列表：按日期分组，每条显示分类图标、备注、金额
- 右下角 FAB：点击进入添加记录页面

### 5.3 添加记录 (AddRecordScreen)

- 金额输入区（大字体，数字键盘）
- 收入 / 支出切换 Tab
- 分类网格选择器（带图标和颜色）
- 备注输入（可选）
- 日期选择（默认今天）
- 账本选择

### 5.4 统计页面 (StatisticsScreen)

- 顶部：月份范围选择
- 饼图：分类支出占比
- 柱状图：每日收支趋势
- 分类排行列表（金额降序）

### 5.5 预算页面 (BudgetScreen)

- 月度总预算卡片 + 进度条
- 分类预算列表，每项显示已用 / 总额和进度条
- 超支分类高亮（红色提示）

### 5.6 账本页面 (LedgerScreen)

- 账本卡片列表
- 每个账本显示本月收支汇总
- 长按弹出编辑 / 删除
- 新建账本按钮

## 6. CSV 导入

- 支持支付宝和微信账单 CSV 格式
- 自动识别列映射（交易时间、交易分类、收/支、金额、交易对方、商品说明）
- 导入前预览，用户确认后写入数据库
- 导入记录默认归属当前选中账本

## 7. 实施计划

### Phase 1 - 基础框架 + 核心记账（MVP）

- Flutter 项目搭建、主题配置
- Drift 数据库初始化，4 张表定义
- 首页展示记录列表（按日期分组）
- 添加记录页面（手动输入）
- 预置分类管理

### Phase 2 - 统计图表

- 月度概览卡片（收入 / 支出 / 结余）
- 分类饼图
- 每日柱状图
- 分类排行列表

### Phase 3 - 预算管理

- 预算设置页面（总预算 + 分类预算）
- 预算进度追踪（已用 / 总额）
- 超支视觉提示

### Phase 4 - 多账本

- 账本 CRUD
- 首页账本切换
- 按账本筛选统计

### Phase 5 - CSV 导入

- 支付宝账单格式解析
- 微信账单格式解析
- 导入确认界面

## 8. 设计规范

- **主色调：** 白色 / 浅灰背景
- **收入标识色：** 绿色 (#4CAF50)
- **支出标识色：** 红色 (#F44336)
- **字体：** 系统默认字体
- **圆角：** 统一 12px 圆角
- **阴影：** 轻微阴影，营造卡片层次感
