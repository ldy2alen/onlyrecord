import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../database/app_database.dart';
import '../services/backup_service.dart';
import '../services/csv_export_service.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatelessWidget {
  /// 版本号文本（由调用方注入，便于测试；真实值来自 package_info_plus）
  final String? versionText;

  /// 测试注入用数据库；缺省从 Provider 解析（真实应用注册了 `Provider<AppDatabase>`）。
  final AppDatabase? db;

  const SettingsScreen({super.key, this.versionText, this.db});

  /// 懒解析数据库：优先用注入值，否则从 Provider 读取。
  /// 测试不包裹 Provider 时返回 null（入口不可点，不影响渲染）。
  AppDatabase? _resolveDb(BuildContext context) {
    if (db != null) return db;
    try {
      return context.read<AppDatabase>();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedDb = _resolveDb(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          _Section(
            title: '备份与恢复',
            children: [
              _SettingsTile(
                icon: Icons.backup_rounded,
                title: '备份到文件',
                subtitle: '生成备份并选择保存位置',
                onTap: resolvedDb == null
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          final service = BackupService(resolvedDb);
                          // 1. 在应用可写目录生成备份
                          final backupPath = await service.createBackup();
                          final bytes = await service.readBackupBytes(backupPath);
                          final fileName = p.basename(backupPath);
                          // 2. 系统保存对话框
                          final savedPath = await FilePicker.platform.saveFile(
                            dialogTitle: '保存备份',
                            fileName: fileName,
                            type: FileType.custom,
                            allowedExtensions: ['db'],
                            bytes: bytes,
                          );
                          if (savedPath == null) return; // 用户取消

                          // 3. 桌面端 saveFile 只返回路径、不写文件，需自行写入；
                          //    Android/iOS 由插件用 bytes 写。
                          if (!(Platform.isAndroid || Platform.isIOS)) {
                            await File(savedPath).writeAsBytes(bytes);
                          }
                          messenger.showSnackBar(
                            SnackBar(content: Text('备份已保存到：$savedPath')),
                          );
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('备份失败: $e')),
                          );
                        }
                      },
              ),
              _SettingsTile(
                icon: Icons.restore_rounded,
                title: '从备份恢复',
                subtitle: '选择备份文件恢复',
                onTap: resolvedDb == null
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          // 系统打开对话框选备份文件（适当放宽类型，
                          // Android 上 custom+db 无法匹配 MIME 导致不弹框）
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.any,
                          );
                          final path = result?.files.single.path;
                          if (path == null) return; // 用户取消

                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('确认恢复'),
                              content: Text(
                                  '将用所选备份文件覆盖当前所有数据（先自动备份当前库，失败可回滚）。\n\n文件：$path'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('取消'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('确认恢复'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;

                          final ok =
                              await BackupService(resolvedDb).restoreFrom(File(path));
                          if (ok) {
                            messenger.showSnackBar(const SnackBar(
                                content: Text('恢复成功，请重启应用生效')));
                          } else {
                            messenger.showSnackBar(const SnackBar(
                                content: Text('恢复失败，已回滚到原数据，请重启应用')));
                          }
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('恢复失败: $e')),
                          );
                        }
                      },
              ),
            ],
          ),
          _Section(
            title: '数据导出',
            children: [
              _SettingsTile(
                icon: Icons.table_chart_rounded,
                title: '导出 CSV',
                subtitle: '导出记录供 Excel 分析',
                onTap: resolvedDb == null
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await CsvExportService(resolvedDb).shareCsv();
                          messenger.showSnackBar(
                            const SnackBar(content: Text('CSV 已生成并分享')),
                          );
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('导出失败: $e')),
                          );
                        }
                      },
              ),
            ],
          ),
          _Section(
            title: '关于',
            children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: '版本',
                subtitle: '版本 ${versionText ?? '—'}',
                onTap: null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8, top: 12),
          child: Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Card(
          child: Column(children: children),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: AppTextStyles.bodyLarge),
      subtitle: Text(subtitle, style: AppTextStyles.bodyMedium),
      trailing: onTap != null ? const Icon(Icons.chevron_right_rounded) : null,
      onTap: onTap,
    );
  }
}
