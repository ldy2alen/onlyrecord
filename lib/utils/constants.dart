import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF00897B);
  static const Color primaryLight = Color(0xFF4DB6AC);
  static const Color primaryDark = Color(0xFF004D40);
  static const Color accent = Color(0xFF26A69A);

  static const Color income = Color(0xFF43A047);
  static const Color incomeLight = Color(0xFFE8F5E9);
  static const Color expense = Color(0xFFEF5350);
  static const Color expenseLight = Color(0xFFFFEBEE);

  static const Color background = Color(0xFFFAFBFA);
  static const Color cardBackground = Colors.white;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F7F5);

  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textTertiary = Color(0xFF9E9E9E);
  static const Color divider = Color(0xFFEEEEEE);

  static const Color shadow = Color(0x1A00897B);

  static const List<String> palette = [
    '#FF9800', '#2196F3', '#E91E63', '#9C27B0', '#795548',
    '#F44336', '#3F51B5', '#4CAF50', '#FFC107', '#00BCD4',
    '#8BC34A', '#FF5722', '#607D8B', '#009688', '#673AB7',
  ];
}

class AppSpacing {
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
  static const double s32 = 32.0;
  static const double s48 = 48.0;
}

class AppTextStyles {
  static const TextStyle displayLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );
  static const TextStyle headlineMedium = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );
  static const TextStyle titleLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
  );
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    color: AppColors.textSecondary,
  );
  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );
}

class AppIcons {
  static const Map<String, IconData> iconMap = {
    'restaurant': Icons.restaurant,
    'directions_car': Icons.directions_car,
    'shopping_cart': Icons.shopping_cart,
    'sports_esports': Icons.sports_esports,
    'home': Icons.home,
    'local_hospital': Icons.local_hospital,
    'school': Icons.school,
    'more_horiz': Icons.more_horiz,
    'account_balance': Icons.account_balance,
    'emoji_events': Icons.emoji_events,
    'work': Icons.work,
    'trending_up': Icons.trending_up,
    'redeem': Icons.redeem,
    'book': Icons.book,
    'coffee': Icons.coffee,
    'fitness_center': Icons.fitness_center,
    'pets': Icons.pets,
    'child_care': Icons.child_care,
    'phone_android': Icons.phone_android,
    'flight': Icons.flight,
    'movie': Icons.movie,
    'music_note': Icons.music_note,
    'cake': Icons.cake,
    'local_grocery_store': Icons.local_grocery_store,
    'dry_cleaning': Icons.dry_cleaning,
    'water_drop': Icons.water_drop,
    'electric_bolt': Icons.electric_bolt,
    'wifi': Icons.wifi,
    'local_atm': Icons.local_atm,
    'savings': Icons.savings,
    'card_giftcard': Icons.card_giftcard,
    'volunteer_activism': Icons.volunteer_activism,
    'family_restroom': Icons.family_restroom,
    'chat': Icons.chat,
    'computer': Icons.computer,
  };

  static IconData getIcon(String iconName) {
    return iconMap[iconName] ?? Icons.more_horiz;
  }
}
