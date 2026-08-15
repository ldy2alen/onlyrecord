import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import '../database/app_database.dart';

class ImportResult {
  final int successCount;
  final int skipCount;
  final List<String> errors;

  ImportResult({
    required this.successCount,
    required this.skipCount,
    required this.errors,
  });
}

class CsvImportService {
  final AppDatabase db;

  CsvImportService(this.db);

  Future<ImportResult> importAlipay(File file, int ledgerId) async {
    final content = await file.readAsString(encoding: const Utf8Codec());
    final rows = const CsvToListConverter().convert(content, eol: '\n');

    if (rows.length < 4) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['文件内容不完整']);
    }

    // 支付宝账单：前几行是表头信息，找到包含"交易时间"的行
    int headerIndex = -1;
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString()).toList();
      if (row.contains('交易时间') || row.contains('交易创建时间')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['未找到支付宝账单表头']);
    }

    final header = rows[headerIndex].map((e) => e.toString().trim()).toList();
    final timeIndex = header.indexWhere((h) => h.contains('交易时间') || h.contains('创建时间'));
    final categoryIndex = header.indexWhere((h) => h.contains('交易分类'));
    final typeIndex = header.indexWhere((h) => h.contains('收/支'));
    final amountIndex = header.indexWhere((h) => h == '金额' || h.contains('金额（元）'));
    final noteIndex = header.indexWhere((h) => h.contains('商品说明'));

    int successCount = 0;
    int skipCount = 0;
    List<String> errors = [];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString().trim()).toList();
      if (row.length <= amountIndex || row[amountIndex].isEmpty) continue;

      try {
        final typeStr = typeIndex >= 0 && typeIndex < row.length
            ? row[typeIndex]
            : '';
        final amount = double.tryParse(row[amountIndex]);
        if (amount == null || amount <= 0) {
          skipCount++;
          continue;
        }

        String type = 'expense';
        if (typeStr.contains('收入')) type = 'income';

        int categoryId =
            await _getCategoryId(type, categoryIndex >= 0 ? row[categoryIndex] : null);

        DateTime? date;
        if (timeIndex >= 0 && timeIndex < row.length) {
          date = _parseDate(row[timeIndex]);
        }
        date ??= DateTime.now();

        String? note;
        if (noteIndex >= 0 && noteIndex < row.length) {
          note = row[noteIndex].isNotEmpty ? row[noteIndex] : null;
        }

        await db.insertRecord(RecordsCompanion.insert(
          amount: amount.abs(),
          type: type,
          categoryId: categoryId,
          ledgerId: ledgerId,
          note: Value(note),
          date: date.millisecondsSinceEpoch,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ));

        successCount++;
      } catch (e) {
        errors.add('第 ${i + 1} 行: $e');
        skipCount++;
      }
    }

    return ImportResult(
      successCount: successCount,
      skipCount: skipCount,
      errors: errors,
    );
  }

  Future<ImportResult> importWechat(File file, int ledgerId) async {
    final content = await file.readAsString(encoding: const Utf8Codec());
    final rows = const CsvToListConverter().convert(content, eol: '\n');

    if (rows.length < 4) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['文件内容不完整']);
    }

    // 微信账单：前几行是概览信息，找到包含"交易时间"的行
    int headerIndex = -1;
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString()).toList();
      if (row.contains('交易时间')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      return ImportResult(successCount: 0, skipCount: 0, errors: ['未找到微信账单表头']);
    }

    final header = rows[headerIndex].map((e) => e.toString().trim()).toList();
    final timeIndex = header.indexOf('交易时间');
    final categoryIndex = header.indexOf('交易类型');
    final typeIndex = header.indexWhere((h) => h.contains('收/支'));
    final amountIndex = header.indexWhere((h) => h.contains('金额(元)'));
    final noteIndex = header.indexWhere((h) => h.contains('商品'));

    int successCount = 0;
    int skipCount = 0;
    List<String> errors = [];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i].map((e) => e.toString().trim()).toList();
      if (row.length <= amountIndex) continue;

      try {
        final typeStr = typeIndex >= 0 && typeIndex < row.length
            ? row[typeIndex]
            : '';
        final amountStr = row[amountIndex].replaceAll(RegExp(r'[¥￥\s]'), '');
        final amount = double.tryParse(amountStr);
        if (amount == null || amount <= 0) {
          skipCount++;
          continue;
        }

        String type = 'expense';
        // 微信「收/支」列取值有 `/收` `/支` 和 `收入` `支出` 两种格式，
        // 加上 `+`（部分版本金额带 + 号）。只判 `收入` 会把 `/收` 误判为支出。
        if (typeStr.contains('收入') || typeStr.contains('+') || typeStr.contains('/收')) {
          type = 'income';
        }

        int categoryId =
            await _getCategoryId(type, categoryIndex >= 0 ? row[categoryIndex] : null);

        DateTime? date;
        if (timeIndex >= 0 && timeIndex < row.length) {
          date = _parseDate(row[timeIndex]);
        }
        date ??= DateTime.now();

        String? note;
        if (noteIndex >= 0 && noteIndex < row.length) {
          note = row[noteIndex].isNotEmpty ? row[noteIndex] : null;
        }

        await db.insertRecord(RecordsCompanion.insert(
          amount: amount.abs(),
          type: type,
          categoryId: categoryId,
          ledgerId: ledgerId,
          note: Value(note),
          date: date.millisecondsSinceEpoch,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ));

        successCount++;
      } catch (e) {
        errors.add('第 ${i + 1} 行: $e');
        skipCount++;
      }
    }

    return ImportResult(
      successCount: successCount,
      skipCount: skipCount,
      errors: errors,
    );
  }

  Future<int> _getCategoryId(String type, String? categoryName) async {
    final categories = await db.getCategoriesByType(type);
    if (categoryName != null) {
      final match = categories.where(
          (c) => categoryName.contains(c.name) || c.name.contains(categoryName));
      if (match.isNotEmpty) return match.first.id;
    }
    // 默认归类为"其他"
    final other = categories.where((c) => c.name == '其他');
    if (other.isNotEmpty) return other.first.id;
    return categories.isNotEmpty ? categories.first.id : 1;
  }

  DateTime? _parseDate(String dateStr) {
    // 尝试多种日期格式
    final patterns = [
      RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})\s+\d{1,2}:\d{1,2}:\d{1,2}'),
      RegExp(r'(\d{4})/(\d{1,2})/(\d{1,2})\s+\d{1,2}:\d{1,2}:\d{1,2}'),
      RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})'),
      RegExp(r'(\d{4})/(\d{1,2})/(\d{1,2})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(dateStr);
      if (match != null) {
        final year = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final day = int.parse(match.group(3)!);
        return DateTime(year, month, day);
      }
    }
    return null;
  }
}
