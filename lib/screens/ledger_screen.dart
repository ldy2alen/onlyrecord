import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' hide Column;
import '../database/app_database.dart';
import '../providers/ledger_provider.dart';
import '../utils/constants.dart';

class LedgerScreen extends StatelessWidget {
  const LedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ledgerProvider = context.watch<LedgerProvider>();
    final ledgers = ledgerProvider.ledgers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('账本管理'),
      ),
      body: ledgers.isEmpty
          ? _buildEmptyState(context)
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.s16),
              itemCount: ledgers.length,
              itemBuilder: (context, index) {
                final ledger = ledgers[index];
                final isCurrent =
                    ledgerProvider.currentLedger?.id == ledger.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildLedgerCard(context, ledger, isCurrent),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'ledger_fab',
        onPressed: () => _showAddSheet(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildLedgerCard(
      BuildContext context, Ledger ledger, bool isCurrent) {
    return GestureDetector(
      onTap: () {
        context.read<LedgerProvider>().setCurrentLedger(ledger);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('已切换到「${ledger.name}」')));
      },
      onLongPress: () => _showEditSheet(context, ledger),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Left accent stripe
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: isCurrent ? AppColors.primary : Colors.transparent,
                  borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(16)),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppColors.primaryLight.withValues(alpha: 0.2)
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Icon(
                            AppIcons.getIcon(ledger.icon),
                            color: isCurrent
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(ledger.name,
                                    style: TextStyle(
                                        fontWeight: isCurrent
                                            ? FontWeight.bold
                                            : FontWeight.w500)),
                                if (ledger.isDefault) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('默认',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w500)),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                                '${DateTime.fromMillisecondsSinceEpoch(ledger.createdAt).year}年创建',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[500])),
                          ],
                        ),
                      ),
                      if (isCurrent)
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.primary, size: 22)
                      else
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textSecondary, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.book_outlined, size: 36, color: Colors.grey[400]),
          ),
          const SizedBox(height: 16),
          Text('暂无账本',
              style: TextStyle(fontSize: 16, color: Colors.grey[500])),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('创建账本'),
            onPressed: () => _showAddSheet(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    final nameController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(AppSpacing.s24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('新建账本', style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.s20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '账本名称',
                hintText: '例如：旅行账本',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              autofocus: true,
            ),
            const SizedBox(height: AppSpacing.s24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final entry = LedgersCompanion.insert(
                        name: name,
                        icon: 'book',
                        createdAt: DateTime.now().millisecondsSinceEpoch,
                      );
                      try {
                        await context.read<LedgerProvider>().addLedger(entry);
                        Navigator.pop(ctx);
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('创建失败: $e')));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('创建'),
                  ),
                ),
              ],
            ),
            SizedBox(
                height: MediaQuery.of(ctx).viewInsets.bottom + 16),
          ],
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context, Ledger ledger) {
    final nameController = TextEditingController(text: ledger.name);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(AppSpacing.s24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('编辑账本', style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.s20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '账本名称',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
              autofocus: true,
            ),
            const SizedBox(height: AppSpacing.s24),
            Row(
              children: [
                if (!ledger.isDefault)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        try {
                          await context
                              .read<LedgerProvider>()
                              .deleteLedger(ledger.id);
                          Navigator.pop(ctx);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('账本已删除')));
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('删除失败: $e')));
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.expense,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                        side: const BorderSide(color: AppColors.expense),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('删除'),
                    ),
                  ),
                if (!ledger.isDefault)
                  const SizedBox(width: AppSpacing.s12),
                Expanded(
                  flex: ledger.isDefault ? 1 : 1,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final entry = LedgersCompanion(
                        id: Value(ledger.id),
                        name: Value(name),
                        icon: Value(ledger.icon),
                        createdAt: Value(ledger.createdAt),
                      );
                      try {
                        await context
                            .read<LedgerProvider>()
                            .updateLedger(entry);
                        Navigator.pop(ctx);
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('保存失败: $e')));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('保存'),
                  ),
                ),
              ],
            ),
            SizedBox(
                height: MediaQuery.of(ctx).viewInsets.bottom + 16),
          ],
        ),
      ),
    );
  }
}
