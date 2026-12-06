import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../widgets/category_breakdown_list.dart';
import '../widgets/category_doughnut_chart.dart';

/// Dedicated Analytics view displaying category doughnut chart & breakdown.
class AnalyticsView extends ConsumerWidget {
  const AnalyticsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final slices = ref.watch(categoryBreakdownProvider);
    final summary = ref.watch(monthlySummaryProvider);

    return CustomScrollView(
      physics: AppTheme.scrollPhysics,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Analytics',
                  style: theme.textTheme.headlineSmall,
                ),
                const ThemeToggleButton(),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CategoryDoughnutChart(
              slices: slices,
              totalExpenses: summary.totalExpenses,
            ),
          ),
        ),
        if (slices.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text(
                'Category Breakdown',
                style: theme.textTheme.headlineSmall?.copyWith(fontSize: 17),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
              child: CategoryBreakdownList(slices: slices),
            ),
          ),
        ],
      ],
    );
  }
}
