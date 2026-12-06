import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/widgets/antigravity_spring_button.dart';
import '../../../analytics/presentation/views/analytics_view.dart';
import '../../../dashboard/presentation/views/dashboard_view.dart';
import '../../../transactions/presentation/views/all_transactions_view.dart';
import '../../../transactions/presentation/widgets/add_expense_bottom_sheet.dart';
import '../widgets/glass_bottom_nav_bar.dart';

/// Clean root navigation shell hosting Dashboard, Analytics, and History.
class MainShellView extends StatefulWidget {
  const MainShellView({super.key});

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = [
      DashboardView(onSeeAllTransactions: () => _selectTab(2)),
      const AnalyticsView(),
      const AllTransactionsView(),
    ];

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey(_currentIndex),
            child: pages[_currentIndex],
          ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: AntigravitySpringButton(
          onTap: () => showAddExpenseBottomSheet(context),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: theme.colorScheme.primary,
              boxShadow: AppColors.cardShadow(theme.brightness),
            ),
            child: Icon(
              Icons.add_rounded,
              color: theme.colorScheme.onPrimary,
              size: 28,
            ),
          ),
        ),
      ),
      bottomNavigationBar: GlassBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _selectTab,
      ),
    );
  }
}
