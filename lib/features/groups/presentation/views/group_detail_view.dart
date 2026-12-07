import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/antigravity_card.dart';
import '../providers/group_providers.dart';
import '../widgets/add_group_expense_sheet.dart';

/// Displays group total spend, simplified settlements ("who owes whom"),
/// and the shared expense list for a specific group.
class GroupDetailView extends ConsumerWidget {
  const GroupDetailView({
    super.key,
    required this.groupId,
  });

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final groups = ref.watch(groupListProvider);
    final groupIndex = groups.indexWhere((g) => g.id == groupId);

    if (groupIndex == -1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group')),
        body: const Center(child: Text('Group not found.')),
      );
    }

    final group = groups[groupIndex];
    final settlements = group.settlements;

    return Scaffold(
      appBar: AppBar(
        title: Text(group.name),
        actions: [
          IconButton(
            tooltip: 'Delete group',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.expenseRed,
            ),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete group?'),
                  content: Text('Delete "${group.name}" and all its expenses?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.expenseRed,
                      ),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await ref.read(groupListProvider.notifier).deleteGroup(group.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddGroupExpenseSheet(context, group: group),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: CustomScrollView(
        physics: AppTheme.scrollPhysics,
        slivers: [
          // Summary Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: AntigravityCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Group Spend',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(group.totalSpend),
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: group.members.map((m) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: context.appTheme.subtleSurface,
                          ),
                          child: Text(
                            m,
                            style: theme.textTheme.labelMedium,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Settlements Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: AntigravityCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Settlements',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    if (settlements.isEmpty)
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                            color: AppColors.incomeGreen,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'All balances are settled',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      )
                    else
                      ...settlements.map((s) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${s.fromMember} owes ${s.toMember}',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.format(s.amount),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: AppColors.expenseRed,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ),

          // Expenses Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Group Expenses',
                style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17),
              ),
            ),
          ),

          if (group.expenses.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Center(
                  child: Text(
                    'No group expenses yet. Tap + Add Expense.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.appTheme.mutedText,
                    ),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = group.expenses[index];
                    return Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => ref
                          .read(groupListProvider.notifier)
                          .deleteGroupExpense(
                            groupId: group.id,
                            expenseId: item.id,
                          ),
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.only(right: 20),
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: AppColors.expenseRed.withValues(alpha: 0.14),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.expenseRed,
                        ),
                      ),
                      child: AntigravityCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.12),
                              ),
                              child: Icon(
                                Icons.receipt_rounded,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Paid by ${item.paidBy} · Split ${item.splitAmong.length} ways · '
                                    '${DateFormat('MMM d').format(item.date)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontSize: 12,
                                      color: context.appTheme.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              CurrencyFormatter.format(item.amount),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: group.expenses.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
