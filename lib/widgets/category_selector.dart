import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../utils/constants.dart';

class CategorySelector extends StatelessWidget {
  final List<Category> categories;
  final int? selectedCategoryId;
  final ValueChanged<int> onSelected;
  final VoidCallback? onAddCategory;
  final bool horizontalScroll;

  const CategorySelector({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
    this.onAddCategory,
    this.horizontalScroll = false,
  });

  @override
  Widget build(BuildContext context) {
    if (horizontalScroll) {
      return _buildHorizontal();
    }
    return _buildWrap();
  }

  Widget _buildHorizontal() {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == categories.length) {
            return _buildAddButton();
          }
          final cat = categories[index];
          final isSelected = cat.id == selectedCategoryId;
          final color = Color(
            int.parse(cat.color.substring(1), radix: 16) + 0xFF000000,
          );
          return _buildCircleItem(cat, isSelected, color);
        },
      ),
    );
  }

  Widget _buildCircleItem(Category cat, bool isSelected, Color color) {
    return GestureDetector(
      onTap: () => onSelected(cat.id),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.15)
                  : AppColors.surfaceVariant,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(color: color, width: 2.5)
                  : null,
            ),
            child: Center(
              child: Icon(
                AppIcons.getIcon(cat.icon),
                color: isSelected ? color : AppColors.textSecondary,
                size: 22,
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 52,
            child: Text(
              cat.name,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? color : AppColors.textSecondary,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: onAddCategory,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.divider,
                  style: BorderStyle.solid),
            ),
            child: const Icon(Icons.add_rounded,
                size: 22, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          const SizedBox(
            width: 52,
            child: Text(
              '添加',
              style: TextStyle(
                  fontSize: 11, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWrap() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ...categories.map((cat) {
          final isSelected = cat.id == selectedCategoryId;
          final color = Color(
            int.parse(cat.color.substring(1), radix: 16) + 0xFF000000,
          );
          return GestureDetector(
            onTap: () => onSelected(cat.id),
            child: Tooltip(
              message: cat.name,
              preferBelow: false,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color
                      : color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: isSelected
                      ? Border.all(color: color, width: 1.5)
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.getIcon(cat.icon),
                      color: isSelected ? Colors.white : color,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      cat.name,
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        _buildWrapAddButton(),
      ],
    );
  }

  Widget _buildWrapAddButton() {
    return GestureDetector(
      onTap: onAddCategory,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, size: 14, color: AppColors.textSecondary),
            SizedBox(width: 2),
            Text('添加',
                style: TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
