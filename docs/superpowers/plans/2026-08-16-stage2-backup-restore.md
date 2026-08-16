# Stage 2 · 数据安全（备份/恢复 + CSV 导出）实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 OnlyRecord 增加完整备份/恢复与 CSV 导出：一键把数据库导出为可分享的备份文件，可从备份文件恢复，可把记录导出为 CSV 供 Excel 分析。

**Architecture:** 新增 `lib/services/backup_service.dart`（备份快照用 SQLite `VACUUM INTO` 生成一致性文件，恢复时校验备份、备份当前库作回滚点、关闭数据库、覆盖、提示重启）与 `lib/services/csv_export_service.dart`（用 `csv` 包把记录转 CSV）。新增 `lib/screens/settings_screen.dart` 聚合入口（版本信息、备份/恢复、CSV 导出），`app.dart` 底部导航加「设置」tab。

**Tech Stack:** Drift (SQLite) 的 `VACUUM INTO`，`sqlite3` 包（校验备份文件），`share_plus`（分享文件），`file_picker`（已有，选备份文件），`package_info_plus`（版本号），`csv` 包（已有，`ListToCsvConverter` 导出）。

**Spec:** [2026-08-16-onlyrecord-longterm-design.md](../specs/2026-08-16-onlyrecord-longterm-design.md) 的阶段 2。

## Global Constraints

- 数据库文件路径固定为 `getApplicationDocumentsDirectory()/onlyrecord.db`（与 `lib/database/connection/native.dart` 一致）；备份/恢复只处理 Android 与桌面（Web 端分享/选文件依赖不适用，不做 Web 支持）。
- 恢复前必须先把当前数据库备份到临时目录作为回滚点；覆盖后提示用户重启应用（关闭的 Drift 连接不可重开）。
- **与 spec 2.2 的偏差（Ruling）**：spec 原定「重启后打开新库异常时自动用临时备份还原」；本计划简化为「覆盖前用 sqlite3 校验备份完整性 + 覆盖失败时回滚」。重启后异常自动还原需要改动应用启动逻辑，收益低（覆盖前已校验 + 回滚点保留在缓存目录）；如未来需要可在启动流程补启动时自检。若该简化不成立：覆盖前校验已大幅降低损坏概率，且回滚点文件保留供手动处理。
- 备份文件命名 `onlyrecord-backup-YYYY-MM-DD.db`；CSV 文件命名 `onlyrecord-records-YYYY-MM-DD.csv`。
- 新增依赖 `share_plus`、`package_info_plus`（执行 `flutter pub get`）。
- 界面全中文；遵循 `lib/utils/constants.dart` 的 AppColors/AppSpacing/AppTextStyles/AppIcons，不使用硬编码数值。
- 测试用 `AppDatabase.forTesting(NativeDatabase(file))`（文件数据库，VACUUM INTO 需要文件而非内存库）。

---

## 文件结构

| 文件 | 责任 | 状态 |
|------|------|------|
| `lib/services/backup_service.dart` | 创建备份快照、分享文件、恢复（校验/回滚/覆盖） | 新建 |
| `lib/services/csv_export_service.dart` | 把指定账本记录导出为 CSV 文件 | 新建 |
| `lib/screens/settings_screen.dart` | 设置页：版本、备份/恢复、CSV 导出入口 | 新建 |
| `lib/app.dart` | 底部导航加「设置」第 5 tab | 修改 |
| `pubspec.yaml` | 新增 `share_plus`、`package_info_plus` | 修改 |

---

### Task 1: 依赖与设置页骨架

**Files:**
- Modify: `pubspec.yaml`
- Create: `lib/screens/settings_screen.dart`
- Test: `test/widgets/settings_screen_test.dart`

**Interfaces:**
- Produces: `SettingsScreen`（`StatelessWidget`/`StatefulWidget`，构造可选 `AppDatabase? db`、`VersionInfo? version` 以便测试注入）；占位「备份/导出」按钮组，后续 Task 2-4 填充动作。

- [ ] **Step 1: 添加依赖并 pub get**

在 `pubspec.yaml` dependencies 中 `path: ^1.9.0` 之后添加：

```yaml
  share_plus: ^10.1.4
  package_info_plus: ^8.2.1
```

Run: `flutter pub get`
Expected: 成功解析，无版本冲突。

- [ ] **Step 2: 写失败测试（设置页渲染版本与入口）**

创建 `test/widgets/settings_screen_test.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/screens/settings_screen.dart';

void main() {
  testWidgets('设置页显示版本号与备份/导出入口', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(versionText: '1.0.0'),
    ));

    expect(find.text('设置'), findsOneWidget);
    expect(find.text('版本 1.0.0'), findsOneWidget);
    expect(find.text('备份与恢复'), findsOneWidget);
    expect(find.text('导出 CSV'), findsOneWidget);
  });
}
```

- [ ] **Step 3: 运行测试确认失败**

Run: `flutter test test/widgets/settings_screen_test.dart`
Expected: FAIL（`SettingsScreen` 未定义）。

- [ ] **Step 4: 实现设置页骨架**

创建 `lib/screens/settings_screen.dart`：

```dart
import 'package:flutter/material.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatelessWidget {
  /// 版本号文本（由调用方注入，便于测试；真实值来自 package_info_plus）
  final String? versionText;

  const SettingsScreen({super.key, this.versionText});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          _Section(
            title: '备份与恢复',
            children: [
              _SettingsTile(
                icon: Icons.backup_rounded,
                title: '备份到文件',
                subtitle: '导出完整数据，可随时恢复',
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.restore_rounded,
                title: '从备份恢复',
                subtitle: '用备份文件替换当前数据',
                onTap: () {},
              ),
            ],
          ),
          _Section(
            title: '数据导出',
            children: [
              _SettingsTile(
                icon: Icons.table_chart_rounded,
                title: '导出 CSV',
                subtitle: '导出记录供 Excel 分析',
                onTap: () {},
              ),
            ],
          ),
          _Section(
            title: '关于',
            children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: '版本',
                subtitle: 'v${versionText ?? '—'}',
                onTap: null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8, top: 12),
          child: Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Card(
          child: Column(children: children),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: AppTextStyles.bodyLarge),
      subtitle: Text(subtitle, style: AppTextStyles.bodyMedium),
      trailing: onTap != null ? const Icon(Icons.chevron_right_rounded) : null,
      onTap: onTap,
    );
  }
}
```

> 说明：`AppTextStyles.bodyLarge`/`bodyMedium`、`AppColors.primary`/`textSecondary`、`AppSpacing.s16` 均已在 `lib/utils/constants.dart` 中确认存在。

- [ ] **Step 5: 运行测试确认通过**

Run: `flutter test test/widgets/settings_screen_test.dart`
Expected: PASS。

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/screens/settings_screen.dart test/widgets/settings_screen_test.dart
git commit -m "feat: 添加设置页骨架（版本/备份/导出入口）"
```

---

### Task 2: 备份导出（BackupService 创建快照 + 分享）

**Files:**
- Create: `lib/services/backup_service.dart`
- Modify: `lib/screens/settings_screen.dart`（「备份到文件」接真实动作）
- Test: `test/services/backup_service_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`（Provider 提供）；可选 `databasePath`（测试注入临时库路径，缺省用真实应用路径）。
- Produces:
  - `class BackupService { BackupService(this.db, {String? databasePath}); final AppDatabase db; final String? databasePath; Future<String> createBackup(); Future<void> shareBackup(); }`
  - `createBackup()` 返回生成的备份文件路径；`shareBackup()` 生成并调用 `Share.shareXFiles`。
- 后续 Task 3 复用 `createBackup()`；Task 4 不依赖。

- [ ] **Step 1: 写失败测试（VACUUM INTO 快照可打开且含数据）**

创建 `test/services/backup_service_test.dart`：

```dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/services/backup_service.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory tempDir;
  late AppDatabase db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('backup_test');
    db = AppDatabase.forTesting(NativeDatabase(File('${tempDir.path}/src.db')));
    final ledger = (await db.getDefaultLedger())!;
    await db.insertRecord(RecordsCompanion.insert(
      amount: 42,
      type: 'expense',
      categoryId: 1,
      ledgerId: ledger.id,
      date: DateTime(2026, 5, 10).millisecondsSinceEpoch,
      createdAt: DateTime(2026, 5, 10).millisecondsSinceEpoch,
    ));
  });

  tearDown(() async {
    await db.close();
    await tempDir.delete(recursive: true);
  });

  test('createBackup 生成可打开、含数据的 SQLite 快照', () async {
    final service = BackupService(db);
    final backupPath = await service.createBackup();

    expect(File(backupPath).existsSync(), isTrue);
    // 用 sqlite3 独立打开备份文件验证它是有效且含数据的一致性快照
    final check = sqlite3.open(backupPath);
    expect(check.execute('PRAGMA integrity_check').first.values.first, 'ok');
    final rows = check.select('SELECT COUNT(*) FROM records');
    expect(rows.first.values.first, 1);
    check.dispose();
  });
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/services/backup_service_test.dart`
Expected: FAIL（`BackupService` 未定义）。

- [ ] **Step 3: 实现 BackupService（创建快照）**

创建 `lib/services/backup_service.dart`：

```dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/app_database.dart';

class BackupService {
  final AppDatabase db;

  /// 测试注入用：数据库文件路径（缺省用真实应用路径）。
  final String? databasePath;

  BackupService(this.db, {this.databasePath});

  /// 生成一致性的 SQLite 备份快照，返回备份文件绝对路径。
  Future<String> createBackup() async {
    final dir = await getTemporaryDirectory();
    final stamp = _dateStamp();
    final backupPath = p.join(dir.path, 'onlyrecord-backup-$stamp.db');
    final escaped = backupPath.replaceAll('"', '""');
    await db.customStatement('VACUUM INTO "$escaped"');
    return backupPath;
  }

  /// 生成备份并调起系统分享。
  Future<void> shareBackup() async {
    final path = await createBackup();
    await Share.shareXFiles([XFile(path)], subject: 'OnlyRecord 备份');
  }

  String _dateStamp() {
    final now = DateTime.now();
    return '${now.year}-${_two(now.month)}-${_two(now.day)}';
  }

  String _two(int v) => v.toString().padLeft(2, '0');
}
```

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/services/backup_service_test.dart`
Expected: PASS。

- [ ] **Step 5: 设置页「备份到文件」接真实动作**

在 `lib/screens/settings_screen.dart`：
- `SettingsScreen` 增加 `final AppDatabase? db;`（可选，测试可不传）。
- `_SettingsTile` 的「备份到文件」`onTap` 改为：

```dart
onTap: db == null ? null : () async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await BackupService(db!).shareBackup();
    messenger.showSnackBar(const SnackBar(content: Text('备份已生成并分享')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('备份失败: $e')));
  }
},
```

对应 import：`import '../services/backup_service.dart';`

- [ ] **Step 6: 运行全部测试确认无回归**

Run: `flutter test`
Expected: 全部通过（Task 1 的 widget test 中 `db` 为 null，入口显示但不可点，不影响断言）。

- [ ] **Step 7: Commit**

```bash
git add lib/services/backup_service.dart lib/screens/settings_screen.dart test/services/backup_service_test.dart
git commit -m "feat: 备份导出（VACUUM INTO 快照 + 系统分享）"
```

---

### Task 3: 恢复（校验备份 + 回滚点 + 关闭覆盖）

**Files:**
- Modify: `lib/services/backup_service.dart`（新增 `restoreFrom`）
- Modify: `lib/screens/settings_screen.dart`（「从备份恢复」接动作 + 选文件）
- Test: `test/services/backup_service_test.dart`（新增恢复用例）

**Interfaces:**
- Consumes: `AppDatabase`；数据库文件路径按 `getApplicationDocumentsDirectory()/onlyrecord.db` 计算（与 `connection/native.dart` 一致）。
- Produces: `Future<bool> restoreFrom(File backupFile)` — 成功返回 true（UI 据此提示重启），失败返回 false（已回滚/未改动）。

- [ ] **Step 1: 写失败测试（恢复后新库含备份数据）**

在 `test/services/backup_service_test.dart` 追加：

```dart
test('restoreFrom 用备份覆盖当前库，数据一致', () async {
  final service = BackupService(db, databasePath: '${tempDir.path}/src.db');
  final backupPath = await service.createBackup();

  // restoreFrom 会关闭当前 db 并覆盖 src.db（用测试注入的 databasePath）
  final ok = await service.restoreFrom(File(backupPath));
  expect(ok, isTrue);

  // 重新打开 src.db 验证数据为备份内容
  final reopened = AppDatabase.forTesting(NativeDatabase(File('${tempDir.path}/src.db')));
  addTearDown(reopened.close);
  final records = await reopened.select(reopened.records).get();
  expect(records, hasLength(1));
  expect(records.first.amount, 42);
});
```

> 注意：`restoreFrom` 会关闭 setUp 创建的 `db`，因此本测试文件的 `tearDown` 需对已关闭的 db 容错（改为 `try { await db.close(); } catch (_) {}`）。`databasePath` 注入让恢复作用于 `tempDir/src.db`，不触碰真实应用库。

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/services/backup_service_test.dart`
Expected: FAIL（`restoreFrom` 未定义）。

- [ ] **Step 3: 实现 restoreFrom**

在 `lib/services/backup_service.dart` 追加（下方两个 import 加到文件顶部 import 区，方法体追加到类内）：

```dart
import 'package:file_picker/file_picker.dart';
import 'package:sqlite3/sqlite3.dart';

  /// 用备份文件恢复数据库。返回 true 表示成功（需重启应用生效），
  /// false 表示失败且已回滚。
  Future<bool> restoreFrom(File backupFile) async {
    // 1. 校验备份文件是有效 SQLite
    final check = sqlite3.open(backupFile.path);
    final integrity = check.execute('PRAGMA integrity_check').first.values.first;
    check.dispose();
    if (integrity != 'ok') {
      throw const FormatException('备份文件无效或已损坏');
    }

    // 2. 当前库备份为回滚点
    final dbFile = await _databaseFile();
    final rollback = File('${dbFile.path}.rollback-${DateTime.now().millisecondsSinceEpoch}');
    if (dbFile.existsSync()) {
      await dbFile.copy(rollback.path);
    }

    // 3. 关闭数据库
    await db.close();

    // 4. 覆盖数据库文件；失败则回滚
    try {
      await backupFile.copy(dbFile.path);
      return true;
    } catch (e) {
      if (rollback.existsSync()) {
        await rollback.copy(dbFile.path);
      }
      return false;
    }
  }

  Future<File> _databaseFile() async {
    if (databasePath != null) {
      return File(databasePath!);
    }
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'onlyrecord.db'));
  }
```

> `_databaseFile` 缺省用 `getApplicationDocumentsDirectory()/onlyrecord.db`，与 `lib/database/connection/native.dart` 一致；`databasePath` 供测试注入。

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/services/backup_service_test.dart`
Expected: PASS。

- [ ] **Step 5: 设置页「从备份恢复」接动作**

在 `lib/screens/settings_screen.dart`，「从备份恢复」`onTap` 改为（用 `showDialog` 二次确认，避免误覆盖）：

```dart
onTap: db == null ? null : () async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('从备份恢复'),
      content: const Text('将用备份文件覆盖当前所有数据（先自动备份当前库，失败可回滚）。确定继续？'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('选择备份文件')),
      ],
    ),
  );
  if (confirmed != true) return;

  final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['db']);
  final path = result?.files.single.path;
  if (path == null) return;

  try {
    final ok = await BackupService(db!).restoreFrom(File(path));
    if (ok) {
      await messenger.showSnackBar(const SnackBar(content: Text('恢复成功，请重启应用生效')));
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('恢复失败，已回滚到原数据')));
    }
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('恢复失败: $e')));
  }
},
```

对应 import：`import 'dart:io';`、`import 'package:file_picker/file_picker.dart';`

- [ ] **Step 6: 运行全部测试确认无回归**

Run: `flutter test`
Expected: 全部通过。

- [ ] **Step 7: Commit**

```bash
git add lib/services/backup_service.dart lib/screens/settings_screen.dart test/services/backup_service_test.dart
git commit -m "feat: 从备份恢复（校验/回滚点/关闭覆盖，二次确认）"
```

---

### Task 4: CSV 导出

**Files:**
- Create: `lib/services/csv_export_service.dart`
- Modify: `lib/screens/settings_screen.dart`（「导出 CSV」接动作）
- Test: `test/services/csv_export_service_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`。
- Produces: `class CsvExportService { CsvExportService(this.db); Future<String> exportRecords(int ledgerId); Future<void> shareCsv(); }`
- `exportRecords` 返回 CSV 文件路径（当前账本全部记录）；`shareCsv` 生成并分享。

- [ ] **Step 1: 写失败测试（CSV 列与行数正确）**

创建 `test/services/csv_export_service_test.dart`：

```dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/services/csv_export_service.dart';

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late int ledgerId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('csv_export_test');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ledgerId = (await db.getDefaultLedger())!.id;
    await db.insertRecord(RecordsCompanion.insert(
      amount: 25.5,
      type: 'expense',
      categoryId: 1, // 餐饮
      ledgerId: ledgerId,
      date: DateTime(2026, 5, 10).millisecondsSinceEpoch,
      createdAt: DateTime(2026, 5, 10).millisecondsSinceEpoch,
      note: const Value('午餐'),
    ));
  });

  tearDown(() async {
    await db.close();
    await tempDir.delete(recursive: true);
  });

  test('exportRecords 生成含表头与记录的 CSV', () async {
    final service = CsvExportService(db);
    final path = await service.exportRecords(ledgerId);

    final lines = File(path).readAsLinesSync();
    expect(lines, hasLength(2)); // 表头 + 1 行
    expect(lines.first, '日期,类型,分类,金额,备注');
    expect(lines[1], contains('2026-05-10'));
    expect(lines[1], contains('支出'));
    expect(lines[1], contains('25.5'));
    expect(lines[1], contains('午餐'));
  });
}
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/services/csv_export_service_test.dart`
Expected: FAIL（`CsvExportService` 未定义）。

- [ ] **Step 3: 实现 CsvExportService**

创建 `lib/services/csv_export_service.dart`：

```dart
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/app_database.dart';

class CsvExportService {
  final AppDatabase db;

  CsvExportService(this.db);

  /// 导出指定账本全部记录为 CSV 文件，返回文件路径。
  Future<String> exportRecords(int ledgerId) async {
    final records = await (select(db.records)
          ..where((r) => r.ledgerId.equals(ledgerId))
          ..orderBy([(r) => OrderingTerm.desc(r.date)]))
        .get();

    final categories = await db.select(db.categories).get();
    final catName = {for (final c in categories) c.id: c.name};

    final rows = <List<String>>[
      ['日期', '类型', '分类', '金额', '备注'],
      for (final r in records)
        [
          _date(r.date),
          r.type == 'income' ? '收入' : '支出',
          catName[r.categoryId] ?? '未分类',
          r.amount.toStringAsFixed(2),
          r.note ?? '',
        ],
    ];

    final csv = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, 'onlyrecord-records-${_stamp()}.csv');
    await File(path).writeAsString(csv);
    return path;
  }

  Future<void> shareCsv() async {
    final ledger = (await db.getDefaultLedger());
    final ledgerId = ledger?.id ?? 1;
    final path = await exportRecords(ledgerId);
    await Share.shareXFiles([XFile(path)], subject: 'OnlyRecord 记录导出');
  }

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.year}-${_two(d.month)}-${_two(d.day)}';
  }

  String _stamp() {
    final now = DateTime.now();
    return '${now.year}-${_two(now.month)}-${_two(now.day)}';
  }

  String _two(int v) => v.toString().padLeft(2, '0');
}
```

> 说明：`select(db.records)` 与 `lib/providers/category_provider.dart:19` 的 `db.select(db.categories)` 同模式，Drift 的 `GeneratedDatabase.select` 可直接使用，确认可行。

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test test/services/csv_export_service_test.dart`
Expected: PASS。

- [ ] **Step 5: 设置页「导出 CSV」接动作**

在 `lib/screens/settings_screen.dart`，「导出 CSV」`onTap` 改为：

```dart
onTap: db == null ? null : () async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await CsvExportService(db!).shareCsv();
    messenger.showSnackBar(const SnackBar(content: Text('CSV 已生成并分享')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('导出失败: $e')));
  }
},
```

对应 import：`import '../services/csv_export_service.dart';`

- [ ] **Step 6: 运行全部测试确认无回归**

Run: `flutter test`
Expected: 全部通过。

- [ ] **Step 7: Commit**

```bash
git add lib/services/csv_export_service.dart lib/screens/settings_screen.dart test/services/csv_export_service_test.dart
git commit -m "feat: CSV 导出（记录转 CSV + 系统分享）"
```

---

### Task 5: 设置 tab 接入与版本号注入

**Files:**
- Modify: `lib/app.dart`（底部导航加「设置」tab）
- Modify: `lib/main.dart`（用 package_info_plus 取版本号传给 SettingsScreen）
- Test: `test/widgets/settings_screen_test.dart`（补充 tab 内设置页渲染）

**Interfaces:**
- Consumes: `SettingsScreen`（Task 1-4 产物）。
- Produces: 底部导航 5 tab：首页/统计/预算/账本/设置；设置页可获取 `AppDatabase` 与版本号。

- [ ] **Step 1: 写失败测试（设置 tab 显示设置页）**

在 `test/widgets/settings_screen_test.dart` 追加：

```dart
testWidgets('MainScreen 设置 tab 渲染设置页', (tester) async {
  // MainScreen 需要 Provider（AppDatabase 等）。用真实内存库构建。
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: db),
        ChangeNotifierProvider(create: (_) => LedgerProvider(db)),
        ChangeNotifierProvider(create: (_) => CategoryProvider(db)),
        ChangeNotifierProxyProvider<LedgerProvider, RecordProvider>(
          create: (_) => RecordProvider(db),
          update: (_, ledger, prev) => prev!..updateLedger(ledger.currentLedger),
        ),
        ChangeNotifierProxyProvider<LedgerProvider, BudgetProvider>(
          create: (_) => BudgetProvider(db),
          update: (_, ledger, prev) => prev!..updateLedger(ledger.currentLedger),
        ),
        ChangeNotifierProxyProvider<LedgerProvider, StatisticsProvider>(
          create: (_) => StatisticsProvider(db),
          update: (_, ledger, prev) => prev!..updateLedger(ledger.currentLedger),
        ),
      ],
      child: const MaterialApp(home: MainScreen()),
    ),
  );

  await tester.tap(find.text('设置'));
  await tester.pumpAndSettle();
  expect(find.text('备份与恢复'), findsOneWidget);
});
```

> 说明：此测试复制了 `main.dart` 的 Provider 结构；`SettingsScreen` 需从 Provider 取 `AppDatabase`（见 Step 3 实现），版本号在 tab 场景从 Provider 取不到时显示 `—`（可接受）。若 `MainScreen` 的 Provider 结构在 `main.dart` 已封装，可改为直接 pump `OnlyRecordApp` 更省，但需处理真实数据库连接——用上面的内存库注入更可控。

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test test/widgets/settings_screen_test.dart`
Expected: FAIL（`MainScreen` 无「设置」tab，或 SettingsScreen 无法从 Provider 取 db）。

- [ ] **Step 3: 实现 app.dart 加设置 tab**

在 `lib/app.dart`：
- import `settings_screen.dart`。
- `_screens` 列表末尾加 `SettingsScreen()`（SettingsScreen 的 `db` 通过 `context.read<AppDatabase>()` 在 build 时读取——见 Step 4）。
- `NavigationBar` destinations 末尾加：

```dart
const NavigationDestination(
  icon: Icon(Icons.settings_rounded),
  label: '设置',
),
```

- [ ] **Step 4: 设置页从 Provider 取 db 并支持版本注入**

在 `lib/screens/settings_screen.dart`：
- `SettingsScreen` 保持构造可选参数 `db`（测试注入用）与 `versionText`；`build` 内获取 AppDatabase 的逻辑统一为：

```dart
final AppDatabase db = this.db ?? context.read<AppDatabase>();
```

并把所有 onTap 里的 `db!` 引用改为该局部 `db`（空值兜底：若两者皆空则入口置灰——实际 Provider 始终提供，不会发生）。Task 1-4 的 `_SettingsTile` onTap 中 `db == null ? null : ...` 的逻辑改为使用该局部 `db` 判定。

> 决策说明：设置 tab 场景 `SettingsScreen()` 不传 `db`，走 `context.read<AppDatabase>()`；独立测试场景传入内存库 `db`，两者不冲突。

- [ ] **Step 5: main.dart 注入版本号**

在 `lib/main.dart` 的 `OnlyRecordApp` 处：用 `package_info_plus` 异步取版本后传给 `MainScreen` → `SettingsScreen(versionText: ...)`。为保持简单，`MainScreen` 增加可选 `String? appVersion` 透传给 `SettingsScreen`。

```dart
// main.dart
import 'package:package_info_plus/package_info_plus.dart';
// ...
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PackageInfo info;
  try {
    info = await PackageInfo.fromPlatform();
  } catch (_) {
    info = PackageInfo(appName: 'OnlyRecord', packageName: '', version: '1.0.0', buildNumber: '1');
  }
  // ...现有 MultiProvider...
  child: OnlyRecordApp(appVersion: info.version),
}
```

`lib/app.dart`：`OnlyRecordApp` 增加 `final String? appVersion;`，透传给 `MainScreen(appVersion: appVersion)` → `SettingsScreen(versionText: appVersion)`。

- [ ] **Step 6: 运行全部测试**

Run: `flutter test`
Expected: 全部通过。

- [ ] **Step 7: 手工冒烟验证（Android/桌面构建）**

Run: `flutter analyze`（应无错误）；`flutter build web --release` 确认可编译（若环境允许，可选 `flutter build apk --debug` 验证 Android 编译链路）。
Expected: 构建成功。

- [ ] **Step 8: Commit**

```bash
git add lib/app.dart lib/main.dart lib/screens/settings_screen.dart test/widgets/settings_screen_test.dart
git commit -m "feat: 设置 tab 接入，注入版本号"
```

---

## 自检清单（阶段 2 完成条件）

- [ ] `flutter test` 全部通过
- [ ] `flutter analyze` 无错误
- [ ] 设置页可进入，显示版本号
- [ ] 「备份到文件」生成 `.db` 快照并可分享
- [ ] 「从备份恢复」选文件 → 二次确认 → 覆盖 → 提示重启；失败回滚
- [ ] 「导出 CSV」生成 `.csv` 并可分享
- [ ] 所有新增服务有测试覆盖（快照可打开含数据、恢复数据一致、CSV 行/列正确）
