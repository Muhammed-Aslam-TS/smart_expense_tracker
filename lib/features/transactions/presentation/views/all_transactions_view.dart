import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/models/transaction_category.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../providers/transaction_providers.dart';
import '../widgets/transaction_tile.dart';

/// Full transaction feed with optional category filter chips and clear-all action.
class AllTransactionsView extends ConsumerStatefulWidget {
  const AllTransactionsView({super.key});

  @override
  ConsumerState<AllTransactionsView> createState() =>
      _AllTransactionsViewState();
}

class _AllTransactionsViewState extends ConsumerState<AllTransactionsView> {
  TransactionCategory? _selectedCategory;

  Future<void> _confirmClearAll() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all transactions?'),
        content: const Text(
          'This will permanently delete all saved income and expense entries.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.expenseRed,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (shouldClear == true) {
      await ref.read(transactionListProvider.notifier).clearAllTransactions();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allTransactions = ref.watch(transactionListProvider);
    final filtered = _selectedCategory == null
        ? allTransactions
        : allTransactions
            .where((tx) => tx.category == _selectedCategory)
            .toList(growable: false);

    return CustomScrollView(
      physics: AppTheme.scrollPhysics,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'History',
                  style: theme.textTheme.headlineSmall,
                ),
                Row(
                  children: [
                    if (allTransactions.isNotEmpty) ...[
                      Tooltip(
                        message: 'Clear all transactions',
                        child: InkWell(
                          onTap: _confirmClearAll,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: theme.colorScheme.surface,
                              border:
                                  Border.all(color: theme.colorScheme.outline),
                            ),
                            child: const Icon(
                              Icons.delete_sweep_outlined,
                              size: 20,
                              color: AppColors.expenseRed,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    const ThemeToggleButton(),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: AppTheme.scrollPhysics,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _FilterChip(
                  label: 'All',
                  isSelected: _selectedCategory == null,
                  color: theme.colorScheme.primary,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                ...TransactionCategory.values.map(
                  (category) => _FilterChip(
                    label: category.label,
                    isSelected: _selectedCategory == category,
                    color: category.color,
                    onTap: () => setState(() => _selectedCategory = category),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 14)),
        if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                'No transactions yet.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.appTheme.mutedText,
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
                  final tx = filtered[index];
                  return TransactionTile(
                    transaction: tx,
                    onDismissed: () => ref
                        .read(transactionListProvider.notifier)
                        .deleteTransaction(tx.id),
                  );
                },
                childCount: filtered.length,
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : theme.colorScheme.surface,
          border: Border.all(
            color: isSelected ? color : theme.colorScheme.outline,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? color : theme.textTheme.bodyMedium?.color,
            ),
          ),
        ),
      ),
    );
  }
}
