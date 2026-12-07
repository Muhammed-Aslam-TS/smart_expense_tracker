import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

/// Shared Indian Rupee (₹) formatting utilities using the `en_IN` numbering system.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _standard = NumberFormat.currency(
    locale: AppConstants.currencyLocale,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 2,
  );

  static final NumberFormat _compactWhole = NumberFormat.currency(
    locale: AppConstants.currencyLocale,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 0,
  );

  /// Formats an amount with 2 decimal places, e.g. `₹1,25,000.00`.
  static String format(double amount) => _standard.format(amount);

  /// Formats a rounded whole amount without decimals, e.g. `₹1,250`.
  static String formatWhole(double amount) => _compactWhole.format(amount);
}
