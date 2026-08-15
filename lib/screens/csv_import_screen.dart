import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../database/app_database.dart';
import '../providers/record_provider.dart';
import '../services/csv_import_service.dart';

class CsvImportScreen extends StatefulWidget {
  const CsvImportScreen({super.key});

  @override
  State<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends State<CsvImportScreen> {
  String? _source;
  bool _importing = false;
  ImportResult? _result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('导入账单')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '选择账单来源',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSourceCard(
              '支付宝',
              '支持支付宝导出的 CSV 账单',
              Icons.payment,
              Colors.blue,
              'alipay',
            ),
            const SizedBox(height: 12),
            _buildSourceCard(
              '微信支付',
              '支持微信导出的 CSV 账单',
              Icons.chat_bubble,
              Colors.green,
              'wechat',
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _source == null || _importing ? null : _pickAndImport,
              icon: _importing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.file_upload),
              label: Text(_importing ? '导入中...' : '选择文件并导入'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
            if (_result != null) ...[
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('导入结果',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('成功导入: ${_result!.successCount} 条',
                          style: const TextStyle(color: Colors.green)),
                      Text('跳过: ${_result!.skipCount} 条',
                          style: const TextStyle(color: Colors.orange)),
                      if (_result!.errors.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text('错误详情:',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        ..._result!.errors.take(10).map(
                            (e) => Text(e, style: const TextStyle(fontSize: 12))),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSourceCard(
      String title, String subtitle, IconData icon, Color color, String source) {
    final isSelected = _source == source;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: color, width: 2)
            : BorderSide.none,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: isSelected
            ? Icon(Icons.check_circle, color: color)
            : null,
        onTap: () => setState(() => _source = source),
      ),
    );
  }

  Future<void> _pickAndImport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result == null || result.files.single.path == null) return;

    setState(() {
      _importing = true;
      _result = null;
    });

    try {
      final file = File(result.files.single.path!);
      final provider = context.read<RecordProvider>();
      final db = context.read<AppDatabase>();
      final importService = CsvImportService(db);

      ImportResult importResult;
      if (_source == 'alipay') {
        importResult =
            await importService.importAlipay(file, provider.currentLedgerId);
      } else {
        importResult =
            await importService.importWechat(file, provider.currentLedgerId);
      }

      setState(() {
        _result = importResult;
        _importing = false;
      });

      await provider.loadRecords();
    } catch (e) {
      setState(() {
        _result = ImportResult(
          successCount: 0,
          skipCount: 0,
          errors: ['导入失败: $e'],
        );
        _importing = false;
      });
    }
  }
}
