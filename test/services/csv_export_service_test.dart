import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/services/csv_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory tempDir;
  late AppDatabase db;
  late int ledgerId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('csv_export_test');
    // exportRecords 走 getTemporaryDirectory()（平台通道），测试中将其指向临时目录
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getTemporaryDirectory') return tempDir.path;
      return null;
    });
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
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
