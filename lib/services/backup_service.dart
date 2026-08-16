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
