import 'package:flutter/material.dart';
import '../utils/constants.dart';

enum AppCardTier { prominent, elevated, flat }

class AppCard extends StatelessWidget {
  final AppCardTier tier;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const AppCard({
    super.key,
    this.tier = AppCardTier.elevated,
    required this.child,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final defaultPadding = padding ??
        EdgeInsets.all(tier == AppCardTier.prominent
            ? AppSpacing.s24
            : AppSpacing.s20);
    final defaultMargin = margin ?? EdgeInsets.zero;

    switch (tier) {
      case AppCardTier.prominent:
        return Container(
          margin: defaultMargin,
          padding: defaultPadding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        );
      case AppCardTier.elevated:
        return Container(
          margin: defaultMargin,
          padding: defaultPadding,
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        );
      case AppCardTier.flat:
        return Container(
          margin: defaultMargin,
          padding: defaultPadding,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
          ),
          child: child,
        );
    }
  }
}
