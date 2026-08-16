// 原生平台：用 sqlite3 校验备份文件完整性。
// Web 端走 db_validation_web.dart（不编译 sqlite3，避免 dart:ffi 进 web 构建）。
import 'package:sqlite3/sqlite3.dart';

bool isBackupValid(String path) {
  final check = sqlite3.open(path);
  try {
    final integrity =
        check.select('PRAGMA integrity_check').first.values.first == 'ok';
    if (!integrity) return false;
    // 校验是 OnlyRecord 的库：必须存在 records 表，否则视为无效备份
    final hasSchema = check
        .select("SELECT 1 FROM sqlite_master WHERE type='table' AND name='records'")
        .isNotEmpty;
    return hasSchema;
  } finally {
    check.close();
  }
}
