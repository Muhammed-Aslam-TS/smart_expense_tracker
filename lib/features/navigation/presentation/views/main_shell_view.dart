import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/widgets/antigravity_spring_button.dart';
import '../../../analytics/presentation/views/analytics_view.dart';
import '../../../chat/presentation/views/chat_room_view.dart';
import '../../../chat/presentation/views/chats_list_view.dart';
import '../../../chat/presentation/widgets/create_chat_sheet.dart';
import '../../../dashboard/presentation/views/dashboard_view.dart';
import '../../../groups/presentation/views/groups_view.dart';
import '../../../groups/presentation/widgets/create_group_bottom_sheet.dart';
import '../../../transactions/presentation/views/all_transactions_view.dart';
import '../../../transactions/presentation/widgets/add_expense_bottom_sheet.dart';
import '../widgets/glass_bottom_nav_bar.dart';

/// Clean root navigation shell hosting Home, Stats, Groups, Chats, and History.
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

  Future<void> _onFabPressed() async {
    if (_currentIndex == 2) {
      await showCreateGroupBottomSheet(context);
    } else if (_currentIndex == 3) {
      final createdRoom = await showCreateChatSheet(context);
      if (createdRoom != null && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChatRoomView(room: createdRoom),
          ),
        );
      }
    } else {
      await showAddExpenseBottomSheet(context);
    }
  }

  IconData get _fabIcon {
    if (_currentIndex == 2) return Icons.group_add_rounded;
    if (_currentIndex == 3) return Icons.add_comment_rounded;
    return Icons.add_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages = [
      DashboardView(onSeeAllTransactions: () => _selectTab(4)),
      const AnalyticsView(),
      const GroupsView(),
      const ChatsListView(),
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
          onTap: _onFabPressed,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: theme.colorScheme.primary,
              boxShadow: AppColors.cardShadow(theme.brightness),
            ),
            child: Icon(
              _fabIcon,
              color: theme.colorScheme.onPrimary,
              size: 26,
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
