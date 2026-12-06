import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/transaction_model.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/antigravity_card.dart';

/// Clean transaction row showing category icon, note/category, date, and amount.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.onDismissed,
  });

  final TransactionModel transaction;
  final VoidCallback? onTap;
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = transaction.category;
    final accent = category.color;
    final formattedDate = DateFormat('MMM d, h:mm a').format(transaction.date);
    final formattedAmount = NumberFormat.currency(
      symbol: AppConstants.currencySymbol,
      decimalDigits: 2,
    ).format(transaction.amount);

    final amountPrefix = transaction.isIncome ? '+' : '-';
    final amountColor = transaction.isIncome
        ? AppColors.incomeGreen
        : theme.colorScheme.onSurface;

    final tile = AntigravityCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: accent.withValues(alpha: 0.12),
            ),
            child: Icon(category.icon, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.note ?? category.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  '${category.label} · $formattedDate',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    color: context.appTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$amountPrefix$formattedAmount',
            style: theme.textTheme.titleMedium?.copyWith(
              color: amountColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    if (onDismissed == null) return tile;

    return Dismissible(
      key: ValueKey(transaction.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed?.call(),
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
      child: tile,
    );
  }
}
