import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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
                subtitle: '导出完整数据，可随时恢复',
                onTap: resolvedDb == null
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await BackupService(resolvedDb).shareBackup();
                          messenger.showSnackBar(
                            const SnackBar(content: Text('备份已生成并分享')),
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
                subtitle: '用备份文件替换当前数据',
                onTap: resolvedDb == null
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('从备份恢复'),
                            content: const Text(
                                '将用备份文件覆盖当前所有数据（先自动备份当前库，失败可回滚）。确定继续？'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('选择备份文件'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;

                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['db'],
                        );
                        final path = result?.files.single.path;
                        if (path == null) return;

                        try {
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
