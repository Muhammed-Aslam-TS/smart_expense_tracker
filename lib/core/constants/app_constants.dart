/// Application-wide constants for Hive boxes, formatting, and layout.
class AppConstants {
  AppConstants._();

  /// Hive box names for offline NoSQL persistence.
  static const String transactionsBoxName = 'transactions_box';
  static const String settingsBoxName = 'settings_box';

  /// Key used to persist light/dark theme preference.
  static const String themeModeKey = 'theme_mode';

  /// Default currency symbol displayed across cards and charts.
  static const String currencySymbol = '\$';

  /// Layout radii.
  static const double cardBorderRadius = 20.0;
  static const double sheetBorderRadius = 28.0;
}
