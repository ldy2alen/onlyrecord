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
    final records = await (db.select(db.records)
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
    // 前置 UTF-8 BOM：Windows Excel 才能识别为 UTF-8，避免中文乱码
    await File(path).writeAsString('\uFEFF$csv');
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
