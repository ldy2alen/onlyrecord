import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/database/app_database.dart';
import 'package:onlyrecord/services/csv_import_service.dart';

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late int ledgerId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ledgerId = (await db.getDefaultLedger())!.id;
    tempDir = await Directory.systemTemp.createTemp('onlyrecord_csv_test');
  });

  tearDown(() async {
    await db.close();
    await tempDir.delete(recursive: true);
  });

  test('导入支付宝账单 CSV', () async {
    final file = File('${tempDir.path}/alipay.csv');
    await file.writeAsString('''支付宝交易记录明细查询
账号:[xxxxx]
导出时间:[2026-05-01]
交易时间,交易分类,交易对方,收/支,金额,支付方式,交易状态,交易订单号,商品说明
2026-05-10 12:30:00,餐饮美食,某商户,支出,25.50,余额宝,交易成功,12345,午餐
2026-05-11 09:00:00,工资收入,某公司,收入,8000.00,余额,交易成功,67890,工资
2026-05-12 18:00:00,交通出行,某打车,支出,30.00,银行卡,交易成功,11111,打车
''');

    final result = await CsvImportService(db).importAlipay(file, ledgerId);
    expect(result.successCount, 3);
    expect(result.skipCount, 0);
    expect(result.errors, isEmpty);

    final records = await db.getRecordsByMonth(ledgerId, 2026, 5);
    expect(records, hasLength(3));

    final expense = records.where((r) => r.type == 'expense').toList();
    final income = records.where((r) => r.type == 'income').toList();
    expect(expense, hasLength(2));
    expect(income, hasLength(1));
    expect(income.single.amount, 8000);

    // 交易分类应映射到预置分类「餐饮」「交通」
    final food = await _categoryIdByName(db, 'expense', '餐饮');
    final traffic = await _categoryIdByName(db, 'expense', '交通');
    final lunch = expense.firstWhere((r) => r.note == '午餐');
    final taxi = expense.firstWhere((r) => r.note == '打车');
    expect(lunch.categoryId, food);
    expect(taxi.categoryId, traffic);
  });

  test('导入微信账单 CSV（含 /收 /支 格式）', () async {
    final file = File('${tempDir.path}/wechat.csv');
    await file.writeAsString('''微信支付账单明细
微信昵称:[xxx]
起始时间:[2026-05-01] 终止时间:[2026-05-31]
共8笔记录
交易时间,交易类型,交易对方,商品,收/支,金额(元),支付方式,当前状态,交易单号,商户单号,备注
2026-05-10 13:00:00,商户消费,某便利店,早餐,/支,15.00,零钱,支付成功,1,1,
2026-05-10 20:00:00,微信红包,某群友,红包,/收,66.00,零钱,已存入零钱,2,2,
2026-05-11 10:00:00,商户消费,某餐厅,外卖,支出,42.50,零钱,支付成功,3,3,
''');

    final result = await CsvImportService(db).importWechat(file, ledgerId);
    expect(result.successCount, 3);
    expect(result.skipCount, 0);
    expect(result.errors, isEmpty);

    final records = await db.getRecordsByMonth(ledgerId, 2026, 5);
    expect(records, hasLength(3));

    final income = records.where((r) => r.type == 'income').toList();
    final expense = records.where((r) => r.type == 'expense').toList();
    expect(income, hasLength(1));
    expect(income.single.amount, 66);
    expect(expense, hasLength(2));
  });

  test('文件行数不足返回错误', () async {
    final file = File('${tempDir.path}/short.csv');
    await file.writeAsString('a,b\n1,2\n');

    final result = await CsvImportService(db).importAlipay(file, ledgerId);
    expect(result.successCount, 0);
    expect(result.errors, isNotEmpty);
  });

  test('找不到表头返回错误', () async {
    final file = File('${tempDir.path}/bad.csv');
    await file.writeAsString('a,b,c\n1,2,3\n4,5,6\n7,8,9\n');

    final result = await CsvImportService(db).importAlipay(file, ledgerId);
    expect(result.successCount, 0);
    expect(result.errors, isNotEmpty);
  });
}

Future<int> _categoryIdByName(AppDatabase db, String type, String name) async {
  final categories = await db.getCategoriesByType(type);
  return categories.firstWhere((c) => c.name == name).id;
}
