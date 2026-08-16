# CLAUDE.md

本文件为 Claude Code (claude.ai/code) 在此仓库中工作时提供指引。

## 项目概述

OnlyRecord 是一个轻量级 Flutter 记账应用，界面全部为简体中文。支持 Web、移动端和桌面端，使用 Drift（SQLite ORM）作为数据库，通过条件导入实现跨平台数据库连接。

## 构建与运行命令

```bash
# 构建 Web 版本（主要目标平台）
flutter build web --release

# 使用 Flutter 开发服务器直接运行（无需额外启动 HTTP 服务器）
flutter run -d chrome --release

# 用 Python 提供静态文件服务（需用 tool/serve_web.py：本机 python -m http.server
# 会把 .js 判为 text/plain，导致 canvaskit 等 ESM 模块加载失败、应用白屏）
python tool/serve_web.py

# 修改表模型或数据库查询后，重新生成 Drift 代码
dart run build_runner build
```

## 架构说明

**状态管理：** Provider + ChangeNotifier。四个 Provider 位于 `lib/providers/`：RecordProvider、LedgerProvider、BudgetProvider、StatisticsProvider。均在构造函数中接收 `AppDatabase`，在 `lib/main.dart` 中通过 MultiProvider 注册。

**数据库：** Drift ORM + 代码生成。表模型定义在 `lib/models/`（category.dart、ledger.dart、record.dart、budget.dart）。数据库类为 `lib/database/app_database.dart`，生成代码在 `app_database.g.dart`。当前 Schema 版本为 3。修改任何表类定义或在 AppDatabase 中新增查询后，必须运行 `dart run build_runner build`。

**跨平台数据库连接：** 通过 Dart 条件导入实现，在 `app_database.dart` 中：
- `database/connection/native.dart` — 移动端/桌面端使用 `NativeDatabase`（依赖 `dart:io`）
- `database/connection/web.dart` — Web 端使用 `WebDatabase` + `DriftWebStorage.indexedDbIfSupported`（不依赖 `dart:io`）

`Records` 表使用 `@DataClassName('ExpenseRecord')` 避免与 Dart 3.0 的 `Record` 类型名冲突。`getDailyTotals` 读取当月原始记录后在 Dart 侧按**本地日**聚合（返回键为本地零点时间戳，与前端 `DateTime(y,m,d).millisecondsSinceEpoch` 一致），不要改回按 UTC 日分组的 SQL，否则非 UTC 时区下柱状图键会错位。`AppDatabase.forTesting(QueryExecutor)` 为测试专用构造函数（用内存数据库）。

**导航：** 基于索引的 `IndexedStack` + `NavigationBar`，定义在 `lib/app.dart`。未使用路由包。FAB 通过 `showModalBottomSheet` 打开 `AddRecordSheet`。各类对话框（添加分类、添加预算、编辑账本）也使用底部弹窗。

**Web 部署：** `web/index.html` 加载本地 `sql-wasm.js`（Drift Web 数据库必需）。CDN 版本在国内不稳定，因此本地文件 `web/sql-wasm.js` 和 `web/sql-wasm.wasm` 必须存在。

**sqlite3 hook 配置：** `pubspec.yaml` 的 `hooks.user_defines.sqlite3` 设为 `source: system` + `name_windows: winsqlite3`，让测试的原生资产构建使用 Windows 自带的 `winsqlite3.dll` 而不用从 GitHub 下载。该配置只影响 Dart 原生资产构建（测试），不影响 Web（WASM）与桌面生产构建（`sqlite3_flutter_libs`）。

## 关键设计模式

- `AppColors`、`AppSpacing`、`AppTextStyles`、`AppIcons` 统一定义在 `lib/utils/constants.dart`，不要使用硬编码数值。
- `AppCard` 组件在 `lib/widgets/app_card.dart`，提供三种卡片层级：`prominent`（渐变背景）、`elevated`（带阴影）、`flat`（surfaceVariant 背景）。
- 分类图标以字符串 key 存储（如 `'restaurant'`），通过 `AppIcons.iconMap` 映射到 `IconData`。分类颜色为十六进制字符串（如 `'#FF9800'`）。
- 导入 Drift 时必须使用 `import 'package:drift/drift.dart' hide Column;`，因为 Drift 的 `Column` 与 Flutter 的 `Column` 组件冲突。
- CSV 导入功能（`lib/services/csv_import_service.dart` + `lib/screens/csv_import_screen.dart`）使用 `file_picker`，目前仅在桌面端可用（因依赖 `dart:io` 的 File 类，Web 端不兼容）。

## 测试

```bash
flutter test
```

测试位于 `test/`：`database/app_database_test.dart`（查询与聚合）、`providers/provider_test.dart`（状态逻辑）、`services/csv_import_service_test.dart`（支付宝/微信导入）、`utils/formatters_test.dart`、`widgets/app_card_test.dart`。使用 `AppDatabase.forTesting(NativeDatabase.memory())` 创建内存数据库，不依赖平台通道。运行测试需要能解析到 sqlite3 原生库（见上文 hook 配置说明）。
