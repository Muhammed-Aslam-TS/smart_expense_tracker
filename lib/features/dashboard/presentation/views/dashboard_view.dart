import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../transactions/presentation/widgets/transaction_tile.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/balance_summary_card.dart';
import '../widgets/weekly_spline_chart.dart';

/// Simple, clean Dashboard View showing Monthly Summary, Weekly Spending Chart,
/// and Recent Transactions.
class DashboardView extends ConsumerWidget {
  const DashboardView({
    super.key,
    this.onSeeAllTransactions,
  });

  final VoidCallback? onSeeAllTransactions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summary = ref.watch(monthlySummaryProvider);
    final weeklyPoints = ref.watch(weeklySpendingTrendProvider);
    final transactions = ref.watch(transactionListProvider);
    final recentTransactions = transactions.take(8).toList(growable: false);

    return CustomScrollView(
      physics: AppTheme.scrollPhysics,
      slivers: [
        // Clean header with Light/Dark theme toggle
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Expense Tracker',
                  style: theme.textTheme.headlineSmall,
                ),
                const ThemeToggleButton(),
              ],
            ),
          ),
        ),

        // Monthly Summary Card
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: BalanceSummaryCard(summary: summary),
          ),
        ),

        // Weekly Spending Chart
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: WeeklySplineChart(points: weeklyPoints),
          ),
        ),

        // Recent Transactions Header
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Transactions',
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17),
                ),
                if (onSeeAllTransactions != null && transactions.isNotEmpty)
                  TextButton(
                    onPressed: onSeeAllTransactions,
                    child: const Text('See all'),
                  ),
              ],
            ),
          ),
        ),

        // Empty State or Recent Transaction Feed
        if (recentTransactions.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 40,
                      color: context.appTheme.mutedText,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No transactions yet',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap + to add your first income or expense.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.appTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final tx = recentTransactions[index];
                  return TransactionTile(
                    transaction: tx,
                    onDismissed: () => ref
                        .read(transactionListProvider.notifier)
                        .deleteTransaction(tx.id),
                  );
                },
                childCount: recentTransactions.length,
              ),
            ),
          ),
      ],
    );
  }
}
