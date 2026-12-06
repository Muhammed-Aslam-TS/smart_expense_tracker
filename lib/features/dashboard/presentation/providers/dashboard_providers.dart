import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/transaction_category.dart';
import '../../../../core/models/transaction_model.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';

/// Aggregated financial summary for the active month.
@immutable
class MonthlySummary {
  const MonthlySummary({
    required this.totalBalance,
    required this.totalIncome,
    required this.totalExpenses,
  });

  final double totalBalance;
  final double totalIncome;
  final double totalExpenses;

  double get savingsRate =>
      totalIncome <= 0 ? 0 : ((totalIncome - totalExpenses) / totalIncome).clamp(0.0, 1.0);
}

/// Single day data point for the 7-day spline chart.
@immutable
class DailySpendingPoint {
  const DailySpendingPoint({
    required this.date,
    required this.dayLabel,
    required this.amount,
  });

  final DateTime date;
  final String dayLabel;
  final double amount;
}

/// Category total used by the Analytics doughnut chart and breakdown list.
@immutable
class CategorySpendingSlice {
  const CategorySpendingSlice({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  final TransactionCategory category;
  final double amount;
  final double percentage;
  final int transactionCount;
}

/// Filters transactions belonging to the current calendar month.
final currentMonthTransactionsProvider = Provider<List<TransactionModel>>((ref) {
  final allTransactions = ref.watch(transactionListProvider);
  final now = DateTime.now();

  return allTransactions
      .where((tx) => tx.date.year == now.year && tx.date.month == now.month)
      .toList(growable: false);
});

/// Reactive summary totals ("Total Balance", "Income", "Expenses") for the current month.
final monthlySummaryProvider = Provider<MonthlySummary>((ref) {
  final monthlyTx = ref.watch(currentMonthTransactionsProvider);

  double income = 0;
  double expenses = 0;

  for (final tx in monthlyTx) {
    if (tx.isIncome) {
      income += tx.amount;
    } else {
      expenses += tx.amount;
    }
  }

  return MonthlySummary(
    totalBalance: income - expenses,
    totalIncome: income,
    totalExpenses: expenses,
  );
});

/// Computes the 7-day rolling expense series for the Dashboard spline chart.
final weeklySpendingTrendProvider = Provider<List<DailySpendingPoint>>((ref) {
  final allTransactions = ref.watch(transactionListProvider);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final points = <DailySpendingPoint>[];

  for (int offset = 6; offset >= 0; offset--) {
    final targetDay = today.subtract(Duration(days: offset));
    double dayTotal = 0;

    for (final tx in allTransactions) {
      if (tx.isExpense &&
          tx.date.year == targetDay.year &&
          tx.date.month == targetDay.month &&
          tx.date.day == targetDay.day) {
        dayTotal += tx.amount;
      }
    }

    points.add(
      DailySpendingPoint(
        date: targetDay,
        dayLabel: weekdayLabels[targetDay.weekday - 1],
        amount: dayTotal,
      ),
    );
  }

  return points;
});

/// Computes category expense breakdown sorted descending by spend for Analytics.
final categoryBreakdownProvider = Provider<List<CategorySpendingSlice>>((ref) {
  final monthlyTx = ref.watch(currentMonthTransactionsProvider);
  final expenses = monthlyTx.where((tx) => tx.isExpense).toList(growable: false);

  if (expenses.isEmpty) return const [];

  final totalsByCategory = <TransactionCategory, double>{};
  final countsByCategory = <TransactionCategory, int>{};
  double grandTotal = 0;

  for (final tx in expenses) {
    totalsByCategory[tx.category] =
        (totalsByCategory[tx.category] ?? 0) + tx.amount;
    countsByCategory[tx.category] = (countsByCategory[tx.category] ?? 0) + 1;
    grandTotal += tx.amount;
  }

  final slices = totalsByCategory.entries.map((entry) {
    final pct = grandTotal == 0 ? 0.0 : (entry.value / grandTotal) * 100;
    return CategorySpendingSlice(
      category: entry.key,
      amount: entry.value,
      percentage: pct,
      transactionCount: countsByCategory[entry.key] ?? 0,
    );
  }).toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));

  return slices;
});
