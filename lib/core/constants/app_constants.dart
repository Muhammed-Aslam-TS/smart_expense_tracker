/// Application-wide constants for Hive boxes, formatting, and layout.
class AppConstants {
  AppConstants._();

  /// Hive box names for offline NoSQL persistence.
  static const String transactionsBoxName = 'transactions_box';
  static const String settingsBoxName = 'settings_box';
  static const String groupsBoxName = 'expense_groups_box';
  static const String chatRoomsBoxName = 'chat_rooms_box';
  static const String chatMessagesBoxName = 'chat_messages_box';

  /// Settings keys.
  static const String themeModeKey = 'theme_mode';
  static const String userDisplayNameKey = 'user_display_name';

  /// Indian Rupee currency symbol and locale.
  static const String currencySymbol = '₹';
  static const String currencyLocale = 'en_IN';

  /// Layout radii.
  static const double cardBorderRadius = 20.0;
  static const double sheetBorderRadius = 28.0;
}
