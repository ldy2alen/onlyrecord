import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../database/app_database.dart';
import 'db_validation.dart' if (dart.library.html) 'db_validation_web.dart';

class BackupService {
  final AppDatabase db;

  /// 测试注入用：数据库文件路径（缺省用真实应用路径）。
  final String? databasePath;

  BackupService(this.db, {this.databasePath});

  /// 生成一致性的 SQLite 备份快照到应用可写的临时目录，返回备份文件绝对路径。
  /// 不能直接向外部存储原始路径 VACUUM（Android 分区存储拦截），
  /// 因此先在应用私有可写目录生成，再由调用方用系统保存对话框导出。
  Future<String> createBackup() async {
    final dir = await getTemporaryDirectory();
    final stamp = _dateStamp();
    final backupPath = p.join(dir.path, 'onlyrecord-backup-$stamp.db');
    final escaped = backupPath.replaceAll("'", "''");
    await db.customStatement("VACUUM INTO '$escaped'");
    return backupPath;
  }

  /// 读取备份文件的字节，供系统保存对话框导出。
  Future<Uint8List> readBackupBytes(String path) async {
    return await File(path).readAsBytes();
  }

  /// 用备份文件恢复数据库。返回 true 表示成功（需重启应用生效），
  /// false 表示失败且已回滚。
  Future<bool> restoreFrom(File backupFile) async {
    // 1. 校验备份文件是有效且含 OnlyRecord schema 的 SQLite
    // （垃圾文件会让 integrity_check 抛原始 SqliteException，统一转为 FormatException）
    bool valid;
    try {
      valid = isBackupValid(backupFile.path);
    } catch (_) {
      throw const FormatException('备份文件无效或已损坏');
    }
    if (!valid) {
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

  String _dateStamp() {
    final now = DateTime.now();
    return '${now.year}-${_two(now.month)}-${_two(now.day)}-'
        '${_two(now.hour)}${_two(now.minute)}${_two(now.second)}'
        '-${now.millisecond.toString().padLeft(3, '0')}';
  }

  String _two(int v) => v.toString().padLeft(2, '0');
}
