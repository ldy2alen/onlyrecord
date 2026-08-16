# Stage 1 · 工程地基（正式签名）实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 OnlyRecord 配置正式 release 签名并产出第一个正式签名 APK，作为所有后续版本升级不丢数据的基础。

**Architecture:** keytool 生成 release keystore（`android/app/release-key.jks`），密钥信息写入被 gitignore 的 `android/key.properties`，`build.gradle.kts` 读取并配置 `signingConfigs.release`，release 构建改用正式签名。构建后用 apksigner 验证签名并记录证书指纹。

**Tech Stack:** keytool (OpenJDK 21)，Flutter Android (AGP 9.0.1)，apksigner (build-tools 36.x)

**Spec:** [2026-08-16-onlyrecord-longterm-design.md](../specs/2026-08-16-onlyrecord-longterm-design.md) 的阶段 1。

## Global Constraints

- 包名保持不变 `com.example.onlyrecord`（改包名 = 新应用 = 数据孤立）。
- keystore 与 `key.properties` 必须被 gitignore，**绝不提交**（`android/.gitignore` 已含 `key.properties` / `**/*.jks`，无需改动）。
- keystore 密码随机生成并妥善保管（本机密码管理器），不写入任何会提交的文件。
- 保持 `pubspec.yaml version: 1.0.0+1`（versionCode=1 / versionName=1.0.0），阶段内不递增。
- 若手机上已装 debug 签名版，正式签名版无法覆盖——**先完成阶段 2 备份再迁移**，本阶段不涉及手机迁移。

---

## 文件结构

| 文件 | 责任 | 状态 |
|------|------|------|
| `android/app/release-key.jks` | release 签名密钥库（gitignore，不提交） | 新建 |
| `android/key.properties` | 签名密码/别名/路径（gitignore，不提交） | 新建 |
| `android/app/build.gradle.kts` | 读取 key.properties，配置 release signingConfig | 修改 |

---

### Task 1: 生成 release keystore 与 key.properties

**Files:**
- Create: `android/app/release-key.jks`（gitignored）
- Create: `android/key.properties`（gitignored）

**Interfaces:**
- Produces: `android/app/release-key.jks`（别名 `release-key`）+ `android/key.properties`，Task 2 读取。

- [ ] **Step 1: 生成随机密码（记录到本机密码管理器）**

```bash
python -c "import secrets; print('store=' + secrets.token_urlsafe(16)); print('key=' + secrets.token_urlsafe(16))"
```

将两个值记入本机密码管理器（不写入任何提交文件）。

- [ ] **Step 2: 生成 release keystore**

```bash
"D:/JDK/OpenJDk21U/bin/keytool.exe" -genkey -v \
  -keystore android/app/release-key.jks \
  -alias release-key \
  -keyalg RSA -keysize 2048 -validity 10950 \
  -storepass "<store密码>" -keypass "<key密码>" \
  -dname "CN=OnlyRecord, OU=Personal, O=OnlyRecord, L=Beijing, ST=Beijing, C=CN"
```

Run: 上述命令（替换密码）
Expected: 输出 `已生成 10950 天的有效证书` 等，且 `ls android/app/release-key.jks` 存在。

- [ ] **Step 3: 写入 key.properties**

`android/key.properties` 内容（密码用 Step 1 的随机值）：

```properties
storePassword=<store密码>
keyPassword=<key密码>
keyAlias=release-key
storeFile=release-key.jks
```

- [ ] **Step 4: 验证 gitignore 生效（不提交密钥）**

```bash
git check-ignore android/key.properties android/app/release-key.jks
git status --short | grep -E "release-key|key.properties" || echo "密钥未被 git 跟踪"
```

Expected: `check-ignore` 输出两个路径，`git status` 无密钥相关项。
（本 Task 无 commit——密钥文件均被忽略，无可提交内容。）

---

### Task 2: build.gradle.kts 配置 release 签名

**Files:**
- Modify: `android/app/build.gradle.kts`

**Interfaces:**
- Consumes: `android/key.properties`（Task 1 产物）。
- Produces: `signingConfigs.release`，Task 3 的 `flutter build apk --release` 使用它。

- [ ] **Step 1: 修改 build.gradle.kts 顶部读取 key.properties**

在 `plugins {}` 块之后、`android {}` 之前插入：

```kotlin
import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

- [ ] **Step 2: 新增 signingConfigs.release 并切换 release 签名**

将 `android { ... }` 内的 `buildTypes { release { signingConfig = signingConfigs.getByName("debug") } }` 替换为：

```kotlin
    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // 有正式 keystore 则用正式签名，否则回退 debug 签名（便于无密钥时开发构建）
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
```

- [ ] **Step 3: 语法验证**

```bash
cd android && ./gradlew :app:tasks --offline 2>&1 | tail -3
```

（若因依赖未缓存离线失败，改为 `./gradlew help`；只要 Gradle 配置能解析、无脚本语法错误即通过。）
Expected: 配置解析成功、无 "Could not ... signingConfigs" 类错误。

- [ ] **Step 4: Commit**

```bash
git add android/app/build.gradle.kts
git commit -m "build: 配置 Android release 正式签名"
```

---

### Task 3: 构建正式签名 APK 并验证

**Files:**
- Build: `build/app/outputs/flutter-apk/app-release.apk`

**Interfaces:**
- Consumes: `signingConfigs.release`（Task 2）。

- [ ] **Step 1: 构建 release APK**

```bash
flutter build apk --release
```

Expected: `√ Built build\app\outputs\flutter-apk\app-release.apk`

- [ ] **Step 2: 验证 APK 由正式密钥签名**

```bash
"E:/App/Android/Sdk/build-tools/36.1.0/apksigner.bat" verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Expected: 输出证书 DN 为 `CN=OnlyRecord, ...`，且 SHA1/SHA256 指纹与 Task 1 的 keystore 一致（可再用
`"D:/JDK/OpenJDk21U/bin/keytool.exe" -list -v -keystore android/app/release-key.jks -alias release-key -storepass "<store密码>"` 比对证书指纹）。

- [ ] **Step 3: 记录证书 SHA1 指纹（写入本机备忘，升级一致性核对用）**

```bash
"E:/App/Android/Sdk/build-tools/36.1.0/apksigner.bat" verify --print-certs build/app/outputs/flutter-apk/app-release.apk 2>&1 | grep -i SHA1
```

Expected: 输出形如 `Signer #1 certificate SHA1 digest: <40位hex>`，记录备用。

- [ ] **Step 4: 确认 release 包可安装（可选，需连手机）**

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Expected: `Success`。若手机装有 debug 签名版会因签名不一致失败——属预期，先卸载或跳过（数据迁移见阶段 2）。

- [ ] **Step 5: 无代码改动需提交（产物被 gitignore）**

```bash
git status --short
```

Expected: 工作区干净（仅 build/ 产物，已被忽略）。
