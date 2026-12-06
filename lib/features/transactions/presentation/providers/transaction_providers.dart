import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/models/transaction_category.dart';
import '../../../../core/models/transaction_model.dart';
import '../../../../core/services/hive_storage_service.dart';

/// Provides the Hive storage service instance.
final hiveStorageServiceProvider = Provider<HiveStorageService>((ref) {
  return HiveStorageService();
});

/// Controls and persists the app's Light / Dark [ThemeMode] in Hive.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  HiveStorageService get _storage => ref.read(hiveStorageServiceProvider);

  @override
  ThemeMode build() {
    return _storage.getThemeMode();
  }

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark].
  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await _storage.saveThemeMode(next);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Holds and mutates the reactive list of transactions backed by Hive.
class TransactionListNotifier extends Notifier<List<TransactionModel>> {
  static const Uuid _uuid = Uuid();

  HiveStorageService get _storage => ref.read(hiveStorageServiceProvider);

  @override
  List<TransactionModel> build() {
    return _storage.getAllTransactions();
  }

  /// Adds a new transaction and persists it to Hive.
  Future<void> addTransaction({
    required double amount,
    required TransactionCategory category,
    required TransactionType type,
    required DateTime date,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final transaction = TransactionModel(
      id: _uuid.v4(),
      amount: amount,
      category: category,
      type: type,
      date: date,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
    );

    await _storage.saveTransaction(transaction);
    state = [transaction, ...state]..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Deletes a transaction by [id] from both state and Hive.
  Future<void> deleteTransaction(String id) async {
    await _storage.deleteTransaction(id);
    state = state.where((tx) => tx.id != id).toList(growable: false);
  }

  /// Removes all transactions from both state and Hive.
  Future<void> clearAllTransactions() async {
    await _storage.clearAllTransactions();
    state = const [];
  }

  /// Reloads all transactions from Hive.
  void refresh() {
    state = _storage.getAllTransactions();
  }
}

/// Primary reactive provider for all transactions.
final transactionListProvider =
    NotifierProvider<TransactionListNotifier, List<TransactionModel>>(
  TransactionListNotifier.new,
);
