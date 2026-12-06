import 'package:material_ui/material_ui.dart';

/// Distinguishes incoming funds from outgoing spending.
enum TransactionType {
  expense,
  income,
}

/// Supported transaction categories with labels, icons, and balanced accent colors
/// tuned for legibility on both light and dark surfaces.
enum TransactionCategory {
  food,
  transport,
  shopping,
  entertainment,
  utilities,
  health,
  travel,
  salary,
  freelance,
  other;

  String get label {
    switch (this) {
      case TransactionCategory.food:
        return 'Food';
      case TransactionCategory.transport:
        return 'Transport';
      case TransactionCategory.shopping:
        return 'Shopping';
      case TransactionCategory.entertainment:
        return 'Entertainment';
      case TransactionCategory.utilities:
        return 'Utilities';
      case TransactionCategory.health:
        return 'Health';
      case TransactionCategory.travel:
        return 'Travel';
      case TransactionCategory.salary:
        return 'Salary';
      case TransactionCategory.freelance:
        return 'Freelance';
      case TransactionCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case TransactionCategory.food:
        return Icons.restaurant_rounded;
      case TransactionCategory.transport:
        return Icons.directions_car_rounded;
      case TransactionCategory.shopping:
        return Icons.shopping_bag_rounded;
      case TransactionCategory.entertainment:
        return Icons.movie_rounded;
      case TransactionCategory.utilities:
        return Icons.bolt_rounded;
      case TransactionCategory.health:
        return Icons.favorite_rounded;
      case TransactionCategory.travel:
        return Icons.flight_rounded;
      case TransactionCategory.salary:
        return Icons.account_balance_wallet_rounded;
      case TransactionCategory.freelance:
        return Icons.work_outline_rounded;
      case TransactionCategory.other:
        return Icons.category_rounded;
    }
  }

  Color get color {
    switch (this) {
      case TransactionCategory.food:
        return const Color(0xFF0EA5E9); // Sky Blue
      case TransactionCategory.transport:
        return const Color(0xFF3B82F6); // Blue
      case TransactionCategory.shopping:
        return const Color(0xFF8B5CF6); // Violet
      case TransactionCategory.entertainment:
        return const Color(0xFFF43F5E); // Rose
      case TransactionCategory.utilities:
        return const Color(0xFFF59E0B); // Amber
      case TransactionCategory.health:
        return const Color(0xFF10B981); // Emerald
      case TransactionCategory.travel:
        return const Color(0xFF06B6D4); // Cyan
      case TransactionCategory.salary:
        return const Color(0xFF10B981); // Emerald
      case TransactionCategory.freelance:
        return const Color(0xFF6366F1); // Indigo
      case TransactionCategory.other:
        return const Color(0xFF64748B); // Slate
    }
  }

  /// Expense-only categories shown in the expense entry sheet & pie chart.
  static List<TransactionCategory> get expenseCategories => const [
        TransactionCategory.food,
        TransactionCategory.transport,
        TransactionCategory.shopping,
        TransactionCategory.entertainment,
        TransactionCategory.utilities,
        TransactionCategory.health,
        TransactionCategory.travel,
        TransactionCategory.other,
      ];

  /// Income-only categories shown when adding income.
  static List<TransactionCategory> get incomeCategories => const [
        TransactionCategory.salary,
        TransactionCategory.freelance,
        TransactionCategory.other,
      ];
}
