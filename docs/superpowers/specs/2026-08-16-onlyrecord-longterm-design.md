# OnlyRecord 长期演进设计

> 日期：2026-08-16
> 目标：把 OnlyRecord 打造成可靠、可长期演进、可供家人/朋友持续使用的个人记账应用。
> 使用者范围：小范围分享（家人/朋友），非公开上架。

## 1. 背景与现状

OnlyRecord 为 Flutter 记账应用，功能完整（记录、统计、预算、多账本、CSV 导入），支持 Web / Windows / Android 三端。技术栈：Flutter + Drift(SQLite, Schema v3) + Provider + fl_chart。数据存于 App 私有目录的 SQLite 文件 `onlyrecord.db`，跨平台通过条件导入连接。

当前状态：已能构建 Android release APK（debug 签名），测试 28 项通过，已建 git 仓库。

## 2. 目标与非目标

**目标**：
- 长期升级不丢数据（签名、包名、版本一致）
- 数据安全：完整备份/恢复 + CSV 导出
- 数据利用：搜索/筛选
- 隐私与便利：应用锁（PIN/指纹）、周期记账

**非目标**：
- 公开上架（应用商店）、云同步、多用户
- 自动更新服务器

## 3. 四项不变原则

1. **包名不变**：保持 `com.example.onlyrecord`。改包名 = 新应用 = 旧数据孤立。
2. **签名始终一致**：从阶段 1 起用正式 keystore 签名，所有版本同一签名，保证覆盖安装成功、数据保留。
3. **数据优先**：任何 Schema 变更走 Drift 迁移，绝不丢数据；备份/恢复优先于其他功能落地。
4. **每阶段可独立发布**：一个阶段 = 一个可安装验证的 APK，家人可随时覆盖升级。

## 4. 实施阶段总览

```
阶段1 工程地基（签名/版本）
  ↓
阶段2 数据安全（备份恢复 + CSV 导出）
  ↓
阶段3 数据利用（搜索/筛选）
  ↓
阶段4 新功能（应用锁 + 周期记账，Schema v4）
```

每阶段独立发布，顺序不可倒置（数据安全必须先于会产生新数据的功能）。

---

## 阶段 1 · 工程地基

**目标**：解决长期升级不丢数据的根本——正式签名 + 版本规范。

### 签名
- 用 keytool 生成 `android/app/release-key.jks`（RSA 2048，有效期 30 年，别名胜 release-key）。Android 升级验证的是密钥身份而非证书过期时间，30 年足够；如需要更长，可在 keystore 过期前重新签名发布。
- 密钥信息写入 `android/key.properties`（`storePassword`、`keyPassword`、`keyAlias`、`storeFile`），**加入 `.gitignore`**。
- `android/app/build.gradle.kts`：
  - 读取 `key.properties`（不存在则跳过 release 签名配置，保持 debug 签名，便于开发）。
  - 新增 `signingConfigs.release`，`buildTypes.release.signingConfig` 改为正式签名。

### 包名与版本
- 包名保持不变 `com.example.onlyrecord`。
- 版本规范：`pubspec.yaml` `version: 1.0.0+1` → `versionCode=1`、`versionName=1.0.0`。每发一版 `+1` 递增 versionCode，versionName 语义化递增。

### 升级通道
- 家人通过微信/网盘/局域网拿到新 APK 覆盖安装（同签名即成功）。
- 应用内「关于」页显示版本号，便于核对。不做自动更新。

### 里程碑
1. 生成 keystore + key.properties（gitignore）。
2. build.gradle.kts 配置 release 签名。
3. `flutter build apk --release` 产出正式签名 APK。
4. 用 `apksigner verify --print-certs` 验证签名生效。

### 数据迁移提醒
手机上若已装 debug 签名版，正式签名版无法覆盖（签名不一致），需先卸载（丢数据）。故正式签名应尽早切换；若手机已有重要数据，先完成阶段 2 备份导出再迁移。

---

## 阶段 2 · 数据安全（备份/恢复 + CSV 导出）

**目标**：数据永不丢失——可随时备份、换机/重装可恢复。

### 2.1 完整备份（导出）
- 用 SQLite `VACUUM INTO` 生成一致性快照：`VACUUM INTO '<backupPath>'`（Drift `customStatement`）。避免直接复制正在使用的 db 文件，保证一致性。
- 备份文件命名 `onlyrecord-backup-YYYY-MM-DD.db`，存入 App 临时/缓存目录。
- 通过 `share_plus` 调起系统分享（微信/网盘/文件管理），用户自行保存。
- 备份内容 = 完整数据库（记录、分类、账本、预算、周期规则）。

### 2.2 恢复（导入）
- 入口：设置页「从备份恢复」→ `file_picker` 选择 `.db` 文件。
- 流程：
  1. 校验文件存在且可读。
  2. **备份当前数据库**到临时目录（恢复失败的自动回滚点）。
  3. 关闭当前数据库连接（`await db.close()`）。
  4. 备份文件复制覆盖应用 `onlyrecord.db`。
  5. 提示用户**重启应用**；重启后打开新库，若备份为旧 Schema 版本则触发 Drift 迁移。
  6. 失败回滚：若覆盖后打开新库异常，自动用第 2 步的临时备份还原。
- 安全：恢复前二次确认（将覆盖现有数据）。

### 2.3 CSV 导出
- 复用 `csv` 包：将当前账本全部记录导出为 `onlyrecord-records-YYYY-MM-DD.csv`。
- 列：日期（yyyy-MM-dd）、类型（支出/收入）、分类名、金额、备注。
- `share_plus` 分享。用途为 Excel 分析/存档，不作为恢复用途（区别于完整备份）。

### 2.4 设置页
新增「设置」页面，聚合：版本信息、备份/恢复、CSV 导出入口（阶段 4 追加应用锁、周期记账入口）。

### 依赖
- 新增 `share_plus`（跨平台分享）。

### 里程碑
1. 设置页骨架 + 版本显示。
2. 备份导出可用（生成 + 分享）。
3. 恢复可用（选文件 → 替换 db → 重启）。
4. CSV 导出可用。

---

## 阶段 3 · 数据利用（搜索/筛选）

**目标**：快速定位历史记录——按备注、分类名、金额搜索，并可按类型、时间、分类筛选。

### 3.1 查询
- 新增 `searchRecords(ledgerId, {keyword, type, categoryId, startDate, endDate})`：
  - Drift JOIN 分类表，`LIKE '%keyword%'` 匹配备注与分类名。
  - 支持类型（income/expense）、分类、日期范围过滤。
  - 结果按日期倒序。

### 3.2 Provider 状态
- `RecordProvider` 增加搜索态：`_keyword`、`_typeFilter`、`_categoryFilter`、`_dateRange`（可空）。
- `search(...)`：有搜索词/筛选条件时查询「当前账本 + 全部时间 + 条件」；`clearSearch()` 回到按月视图。
- 现有月度汇总、按日期分组逻辑复用（搜索态下汇总同样生效）。

### 3.3 UI
- 首页 AppBar 下加搜索框（TextField）。
- 输入时下方展示搜索结果（复用按日期分组列表样式）。
- 筛选条：类型、分类下拉、日期范围（底部弹窗/芯片）。
- 空结果提示。

### 依赖
- 无新增依赖。

### 里程碑
1. `searchRecords` 查询 + 测试。
2. 搜索框 + 结果列表。
3. 筛选条件 UI。

---

## 阶段 4 · 新功能（应用锁 + 周期记账）

### 4.1 应用锁（PIN / 指纹）

**目标**：保护记账隐私。

- **PIN**：`flutter_secure_storage` 存 PIN 的加盐 SHA-256 哈希（Android Keystore 加密）。
- **指纹**：`local_auth`（Android BiometricPrompt）；AndroidManifest 加 `USE_BIOMETRIC` 权限；设备不支持时自动仅用 PIN。
- **流程**：
  - 设置页「应用锁」：首次设置 PIN，可选启用指纹。
  - 启动时 `LockGate` 组件先于主页渲染：已启用锁则显示解锁屏（PIN 键盘 + 指纹按钮），验证通过才进入 `MainScreen`。
- **依赖**：`flutter_secure_storage`、`local_auth`。

### 4.2 周期记账

**目标**：房租、工资、订阅等重复收支自动生成记录。

- **数据模型**：新增 `recurring_rules` 表：
  - `id` PK、`amount` REAL、`type` TEXT、`category_id` FK、`ledger_id` FK、`note` TEXT?、
  - `frequency` TEXT（daily/weekly/monthly/yearly）、`start_date` INTEGER、`last_generated_date` INTEGER?、`active` BOOL、`created_at` INTEGER。
- **Schema v3 → v4**：`onUpgrade` 中 `if (from < 4) await m.createTable(recurringRules)`；不动旧表，保证已有数据迁移安全。
- **生成逻辑**：`generateDueRecords()`（打开 App 时调用）：对每条 active 规则，从 `last_generated_date`（无则 `start_date`）到今天按频率补齐到期记录，批量插入并推进 `last_generated_date`。
  - 生成算法写成纯函数（规则 + 截止日期 → 到期日期列表），可单测。
  - 按月规则：每月与 `start_date` 同日；跨月无同日则月末。
- **UI**：
  - 添加记录时可选「设为周期」→ 选频率 → 保存规则。
  - 设置页「周期记账」：规则列表，启停/删除。
- **依赖**：`flutter_secure_storage`、`local_auth`。

### 里程碑
1. Schema v4 迁移通过（含 v3 数据迁移测试）。
2. 生成逻辑纯函数 + 单测。
3. 应用锁可用。
4. 周期规则管理 + 到期生成可用。

---

## 5. 依赖与 Schema 变更汇总

| 阶段 | 新增依赖 | 数据库 |
|------|---------|--------|
| 1 | 无 | 无 |
| 2 | `share_plus` | 无 |
| 3 | 无 | 无（新增查询） |
| 4 | `flutter_secure_storage`、`local_auth` | Schema v3 → v4（新增 recurring_rules） |

## 6. 测试策略

- 阶段 1：构建产出 APK 签名验证（`apksigner verify`）。
- 阶段 2：备份/恢复用内存数据库演练（VACUUM INTO → 恢复 → 数据一致）；CSV 导出断言列与行数。
- 阶段 3：`searchRecords` 关键词/类型/分类/日期过滤的 DB 测试。
- 阶段 4：Schema v4 迁移测试（v3 数据 → 升级 → 旧数据完好 + 新表存在）；周期生成纯函数测试（每月/跨月边界）。

## 7. 发布/升级流程

每阶段完成后：
1. 递增 pubspec `version`（versionCode +1）。
2. `flutter build apk --release`（正式签名）。
3. 自测关键路径 + 跑 `flutter test`。
4. 分享 APK，家人覆盖安装（同包名同签名，数据保留）。

## 8. 风险与对策

| 风险 | 对策 |
|------|------|
| 现有手机为 debug 签名版，换正式签名无法覆盖 | 尽早切换签名；先做阶段 2 备份再迁移 |
| Schema 升级损坏数据 | Drift onUpgrade 只增不改；迁移测试覆盖 v3→v4 |
| 恢复过程中断导致 db 损坏 | 恢复前先自动备份当前 db 到临时文件，失败可回滚 |
| local_auth 在部分设备不可用 | PIN 为兜底，指纹按能力启用 |
