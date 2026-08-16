import 'package:flutter/material.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatelessWidget {
  /// 版本号文本（由调用方注入，便于测试；真实值来自 package_info_plus）
  final String? versionText;

  const SettingsScreen({super.key, this.versionText});

  @override
  Widget build(BuildContext context) {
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
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.restore_rounded,
                title: '从备份恢复',
                subtitle: '用备份文件替换当前数据',
                onTap: () {},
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
                onTap: () {},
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
