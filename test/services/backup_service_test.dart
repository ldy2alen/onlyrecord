import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/services/backup_service.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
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
    // createBackup 走 getTemporaryDirectory()（平台通道），测试中将其指向临时目录
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getTemporaryDirectory') return tempDir.path;
      return null;
    });
  });

  tearDown(() async {
    await db.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    await tempDir.delete(recursive: true);
  });

  test('createBackup 生成可打开、含数据的 SQLite 快照', () async {
    final service = BackupService(db);
    final backupPath = await service.createBackup();

    expect(File(backupPath).existsSync(), isTrue);
    // 用 sqlite3 独立打开备份文件验证它是有效且含数据的一致性快照
    final check = sqlite3.open(backupPath);
    expect(check.select('PRAGMA integrity_check').first.values.first, 'ok');
    final rows = check.select('SELECT COUNT(*) FROM records');
    expect(rows.first.values.first, 1);
    check.close();
  });
}
