import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_expense_tracker/app.dart';
import 'package:smart_expense_tracker/core/constants/app_constants.dart';
import 'package:smart_expense_tracker/core/models/transaction_category.dart';
import 'package:smart_expense_tracker/core/models/transaction_model.dart';
import 'package:smart_expense_tracker/core/services/hive_storage_service.dart';
import 'package:smart_expense_tracker/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:smart_expense_tracker/features/transactions/presentation/providers/transaction_providers.dart';

/// In-memory storage double for fast, deterministic widget tests without disk I/O.
class _InMemoryStorageService extends HiveStorageService {
  final List<TransactionModel> _items = [];
  ThemeMode _themeMode = ThemeMode.light;

  @override
  List<TransactionModel> getAllTransactions() {
    return List<TransactionModel>.from(_items)
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<void> saveTransaction(TransactionModel transaction) async {
    _items.removeWhere((t) => t.id == transaction.id);
    _items.add(transaction);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _items.removeWhere((t) => t.id == id);
  }

  @override
  ThemeMode getThemeMode() => _themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Hive & Riverpod unit tests', () {
    late Directory tempDir;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('expense_hive_test_');
      Hive.init(tempDir.path);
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
    });

    tearDown(() async {
      await Hive.box<TransactionModel>(AppConstants.transactionsBoxName).clear();
      await Hive.box<dynamic>(AppConstants.settingsBoxName).clear();
    });

    tearDownAll(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('starts completely empty with no static data', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(transactionListProvider), isEmpty);

      final summary = container.read(monthlySummaryProvider);
      expect(summary.totalBalance, 0);
      expect(summary.totalIncome, 0);
      expect(summary.totalExpenses, 0);
    });

    test('persists transactions in Hive and computes Riverpod totals & charts',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(transactionListProvider.notifier);
      final now = DateTime.now();

      await notifier.addTransaction(
        amount: 2000.0,
        category: TransactionCategory.salary,
        type: TransactionType.income,
        date: now,
        note: 'Salary',
      );
      await notifier.addTransaction(
        amount: 45.0,
        category: TransactionCategory.food,
        type: TransactionType.expense,
        date: now,
        note: 'Lunch',
      );
      await notifier.addTransaction(
        amount: 30.0,
        category: TransactionCategory.transport,
        type: TransactionType.expense,
        date: now,
        note: 'Taxi',
      );

      final summary = container.read(monthlySummaryProvider);
      expect(summary.totalIncome, 2000.0);
      expect(summary.totalExpenses, 75.0);
      expect(summary.totalBalance, 1925.0);

      final trend = container.read(weeklySpendingTrendProvider);
      expect(trend.length, 7);
      expect(trend.last.amount, 75.0);

      final breakdown = container.read(categoryBreakdownProvider);
      expect(breakdown.length, 2);
      expect(breakdown.first.category, TransactionCategory.food);
      expect(breakdown.first.percentage, closeTo(60.0, 0.01));

      await notifier.clearAllTransactions();
      expect(container.read(transactionListProvider), isEmpty);
      expect(container.read(monthlySummaryProvider).totalBalance, 0);
    });

    test('toggles and persists Light and Dark mode in Hive', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.light);

      await container.read(themeModeProvider.notifier).toggle();
      expect(container.read(themeModeProvider), ThemeMode.dark);

      await container.read(themeModeProvider.notifier).toggle();
      expect(container.read(themeModeProvider), ThemeMode.light);
    });
  });

  group('UI Widget tests', () {
    testWidgets(
        'renders clean empty dashboard, toggles theme, and adds a transaction',
        (tester) async {
      final memoryStorage = _InMemoryStorageService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hiveStorageServiceProvider.overrideWithValue(memoryStorage),
          ],
          child: const SmartExpenseApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Expense Tracker'), findsOneWidget);
      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.text('No transactions yet'), findsOneWidget);

      // Toggle Light -> Dark mode
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);

      // Open Add Transaction bottom sheet
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Add Transaction'), findsOneWidget);

      // Enter Amount and Note, then Save
      await tester.enterText(find.byType(TextFormField).first, '25.50');
      await tester.enterText(find.byType(TextFormField).last, 'Lunch');
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('-\$25.50'), findsNWidgets(2));
      expect(find.text('\$25.50'), findsOneWidget);
    });
  });
}
