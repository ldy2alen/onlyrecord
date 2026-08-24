# OnlyRecord · 轻量记账

一款轻量、界面全中文的记账应用。支持**收支记录、统计图表、预算管理、多账本**与**支付宝 / 微信账单 CSV 导入**，数据纯本地存储，无账号、无云同步。

## 功能特性

- **收支记录** — 按日期分组展示，金额、备注、分类一应俱全，支持增删改
- **统计图表** — 月度收支概览、分类占比饼图、每日收支柱状图、分类排行
- **预算管理** — 月度总预算 + 分类预算，进度条展示，超支红色高亮
- **多账本** — 账本增删改与一键切换，各账本数据独立统计
- **数据备份与恢复** — 一键导出完整数据库快照（`VACUUM INTO`），可从备份文件整体恢复
- **CSV 导出** — 将记录导出为 Excel 可直接打开分析的 CSV 文件
- **CSV 导入** — 解析支付宝、微信导出的账单，自动识别列映射并归类
- **设置页** — 集中管理备份/恢复、CSV 导出与版本信息
- **预置分类** — 8 个支出分类 + 6 个收入分类，可自行增删

## 平台支持

| 平台 | 状态 |
|------|------|
| Web | ✅ 主要目标平台 |
| Windows 桌面 | ✅ |
| Android / iOS | ✅（依赖条件导入，跨平台数据库连接） |

> **数据备份/恢复、CSV 导入/导出目前仅在桌面端与移动端可用**（依赖 `dart:io` 与系统文件对话框，Web 端不兼容）。
>
> Android 从 10 起受**分区存储（Scoped Storage）**约束，备份导出与恢复统一走系统「保存 / 打开」对话框（SAF），不能在共享存储的原始路径直接读写文件。

## 技术栈

- **框架：** Flutter（Dart）
- **数据库：** Drift（SQLite ORM，Schema v3），Web 端使用 `WebDatabase` + IndexedDB
- **状态管理：** Provider + ChangeNotifier
- **图表：** fl_chart
- **CSV 解析：** csv（Dart package）
- **文件/分享：** file_picker（系统保存/打开对话框）、share_plus、package_info_plus

## 环境要求

- Flutter SDK（Dart ≥ 3.0）
- 构建 Web 端需要 `web/index.html` 引用的本地文件 `web/sql-wasm.js` 与 `web/sql-wasm.wasm`（已随仓库提供；CDN 版本在国内不稳定）

## 构建与运行

```bash
# 获取依赖
flutter pub get

# 修改表模型或数据库查询后，重新生成 Drift 代码
dart run build_runner build

# 构建 Web 版本（主要目标平台）
flutter build web --release

# 使用 Flutter 开发服务器直接运行（无需额外启动 HTTP 服务器）
flutter run -d chrome --release

# 用 Python 提供静态文件服务（tool/serve_web.py 修正了 .js 的 MIME，
# python -m http.server 在本机会把 .js 判为 text/plain 导致 canvaskit 白屏）
python tool/serve_web.py

# 构建 Windows 桌面版
flutter build windows --release
```

## 测试

```bash
flutter test
```

测试覆盖：数据库查询（含按月 / 按分类 / 按日聚合）、Provider 状态逻辑、CSV 导入解析（支付宝 / 微信）与导出、数据备份（快照/恢复/回滚）、金额与日期格式化、UI 组件。

> 说明：`pubspec.yaml` 中为 `sqlite3` 包配置了 `hooks: user_defines` 使用系统自带的 `winsqlite3.dll`。这是为了让测试的原生资产构建可离线完成（默认会从 GitHub Releases 下载预编译 SQLite，本机网络环境会超时）；不影响 Web 与 Windows 生产构建（它们分别走 WASM 与 `sqlite3_flutter_libs`）。

## 项目结构

```
lib/
├── main.dart                 # 入口，MultiProvider 注册
├── app.dart                  # MaterialApp、主题、底部导航（IndexedStack + NavigationBar）
├── models/                   # Drift 表模型（record / category / budget / ledger）
├── database/
│   ├── app_database.dart     # 数据库类 + 查询 + 种子数据（Schema v3）
│   └── connection/           # 条件导入：native（移动/桌面）/ web
├── providers/                # Provider 状态管理层
├── screens/                  # 首页 / 统计 / 预算 / 账本 / 设置 / CSV 导入
├── widgets/                  # AppCard、图表、分类选择器、记录列表等
├── services/                 # CSV 导入导出、数据库备份/恢复服务
└── utils/                    # constants（颜色/间距/字体/图标）、formatters
```

## 已知限制

- **数据备份/恢复、CSV 导入/导出仅桌面端与移动端可用**（Web 端不兼容）。
- 备份/恢复后需**重启应用**生效（数据库连接被关闭后不可重开）。
- 测试环境使用系统 `winsqlite3.dll`（SQLite 版本由操作系统决定，较预编译版旧）
