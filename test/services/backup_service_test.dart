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
    // restoreFrom 可能已关闭 db，这里容错处理已关闭的连接。
    try {
      await db.close();
    } catch (_) {}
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

  test('同一天多次备份文件名不冲突（VACUUM INTO 不覆盖已有文件）', () async {
    final service = BackupService(db);
    final first = await service.createBackup();
    final second = await service.createBackup();
    expect(first, isNot(second));
    expect(File(first).existsSync(), isTrue);
    expect(File(second).existsSync(), isTrue);
  });

  test('restoreFrom 覆盖失败时返回 false 且原数据不丢', () async {
    // databasePath 指向父目录不存在的路径：校验通过但覆盖 copy 必然抛错，
    // 走 catch 分支返回 false；原库 src.db 不受影响。
    final service =
        BackupService(db, databasePath: '${tempDir.path}/no-such-dir/db.db');
    final backupPath = await service.createBackup();

    final ok = await service.restoreFrom(File(backupPath));
    expect(ok, isFalse);

    // 重新打开 src.db：原数据仍在（未改动/已回滚）
    final reopened = AppDatabase.forTesting(NativeDatabase(File('${tempDir.path}/src.db')));
    addTearDown(reopened.close);
    final records = await reopened.select(reopened.records).get();
    expect(records, hasLength(1));
    expect(records.first.amount, 42);
  });
}
