import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/antigravity_card.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';

/// Clean interactive doughnut chart showing monthly expenses by category.
class CategoryDoughnutChart extends StatefulWidget {
  const CategoryDoughnutChart({
    super.key,
    required this.slices,
    required this.totalExpenses,
  });

  final List<CategorySpendingSlice> slices;
  final double totalExpenses;

  @override
  State<CategoryDoughnutChart> createState() => _CategoryDoughnutChartState();
}

class _CategoryDoughnutChartState extends State<CategoryDoughnutChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeSlice =
        (_touchedIndex >= 0 && _touchedIndex < widget.slices.length)
            ? widget.slices[_touchedIndex]
            : null;

    return AntigravityCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Expenses by Category',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a slice to inspect category total',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 12,
              color: context.appTheme.mutedText,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: widget.slices.isEmpty
                ? Center(
                    child: Text(
                      'No expenses recorded this month.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.appTheme.mutedText,
                      ),
                    ),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.touchedSection == null) {
                                  _touchedIndex = -1;
                                  return;
                                }
                                _touchedIndex = response
                                    .touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 3,
                          centerSpaceRadius: 58,
                          sections: [
                            for (int i = 0; i < widget.slices.length; i++)
                              _buildSection(
                                slice: widget.slices[i],
                                isTouched: i == _touchedIndex,
                              ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            activeSlice?.category.label ?? 'Total Spent',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 12,
                              color: activeSlice?.category.color ??
                                  context.appTheme.mutedText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyFormatter.formatWhole(
                              activeSlice?.amount ?? widget.totalExpenses,
                            ),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (activeSlice != null)
                            Text(
                              '${activeSlice.percentage.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: activeSlice.category.color,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  PieChartSectionData _buildSection({
    required CategorySpendingSlice slice,
    required bool isTouched,
  }) {
    final radius = isTouched ? 40.0 : 32.0;
    return PieChartSectionData(
      color: slice.category.color,
      value: slice.amount,
      radius: radius,
      showTitle: slice.percentage >= 10,
      title: '${slice.percentage.toStringAsFixed(0)}%',
      titleStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
  }
}
