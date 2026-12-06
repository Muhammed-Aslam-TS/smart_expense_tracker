import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../models/transaction_model.dart';

/// Encapsulates Hive initialization, TypeAdapter registration, transaction CRUD,
/// and theme mode persistence. Starts completely empty with no static data.
class HiveStorageService {
  static bool _isInitialized = false;

  Box<TransactionModel> get _transactionsBox =>
      Hive.box<TransactionModel>(AppConstants.transactionsBoxName);

  Box<dynamic> get _settingsBox =>
      Hive.box<dynamic>(AppConstants.settingsBoxName);

  /// Initializes Hive and opens required boxes. Safe to call multiple times.
  static Future<void> init() async {
    if (_isInitialized) return;

    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(TransactionCategoryAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(TransactionTypeAdapter());
    }

    await Hive.openBox<TransactionModel>(AppConstants.transactionsBoxName);
    await Hive.openBox<dynamic>(AppConstants.settingsBoxName);
    _isInitialized = true;
  }

  /// Reads all stored transactions sorted newest-first.
  List<TransactionModel> getAllTransactions() {
    final items = _transactionsBox.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  /// Inserts or updates a transaction in Hive by its [TransactionModel.id].
  Future<void> saveTransaction(TransactionModel transaction) async {
    await _transactionsBox.put(transaction.id, transaction);
  }

  /// Deletes a transaction by its [id].
  Future<void> deleteTransaction(String id) async {
    await _transactionsBox.delete(id);
  }

  /// Reads the saved [ThemeMode], defaulting to [ThemeMode.light].
  ThemeMode getThemeMode() {
    final stored = _settingsBox.get(AppConstants.themeModeKey) as String?;
    switch (stored) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  /// Persists the selected [ThemeMode] to Hive.
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _settingsBox.put(
      AppConstants.themeModeKey,
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
