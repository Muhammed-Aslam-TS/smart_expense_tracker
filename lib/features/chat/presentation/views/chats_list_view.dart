import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/models/chat_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/antigravity_card.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../providers/chat_providers.dart';
import 'chat_room_view.dart';

/// Displays 1-on-1 chats, Group chats, Trips & Travel, and Celebrations/Functions.
class ChatsListView extends ConsumerStatefulWidget {
  const ChatsListView({super.key});

  @override
  ConsumerState<ChatsListView> createState() => _ChatsListViewState();
}

class _ChatsListViewState extends ConsumerState<ChatsListView> {
  ChatRoomKind? _selectedKind;

  Future<void> _editDisplayName() async {
    final current = ref.read(userDisplayNameProvider);
    final controller = TextEditingController(text: current);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Chat Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Display Name',
            hintText: 'Enter your name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.trim().isNotEmpty) {
      await ref.read(userDisplayNameProvider.notifier).updateName(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final displayName = ref.watch(userDisplayNameProvider);
    final isCloud = FirebaseBootstrap.isReady;

    return CustomScrollView(
      physics: AppTheme.scrollPhysics,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trips & Chats',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: _editDisplayName,
                      borderRadius: BorderRadius.circular(8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCloud
                                ? Icons.cloud_done_outlined
                                : Icons.offline_bolt_outlined,
                            size: 13,
                            color: isCloud
                                ? AppColors.incomeGreen
                                : context.appTheme.mutedText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$displayName · ${isCloud ? 'Firestore Live' : 'Local Mode'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.appTheme.mutedText,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.edit_outlined,
                            size: 12,
                            color: context.appTheme.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const ThemeToggleButton(),
              ],
            ),
          ),
        ),

        // Filter chips (All, 1-on-1, Trip & Travel, Celebration, Function, Group)
        SliverToBoxAdapter(
          child: SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: AppTheme.scrollPhysics,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _KindChip(
                  label: 'All',
                  isSelected: _selectedKind == null,
                  color: theme.colorScheme.primary,
                  onTap: () => setState(() => _selectedKind = null),
                ),
                ...ChatRoomKind.values.map(
                  (kind) => _KindChip(
                    label: kind.label,
                    isSelected: _selectedKind == kind,
                    color: kind.color,
                    onTap: () => setState(() => _selectedKind = kind),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 14)),

        roomsAsync.when(
          loading: () => const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('Error: $err')),
          ),
          data: (rooms) {
            final filtered = _selectedKind == null
                ? rooms
                : rooms
                    .where((r) => r.kind == _selectedKind)
                    .toList(growable: false);

            if (filtered.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 42,
                          color: context.appTheme.mutedText,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No chats or trips yet',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap + to start a 1-on-1 chat, Trip & Travel room, '
                          'or Celebration / Function group with live location.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: context.appTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final room = filtered[index];
                    return Dismissible(
                      key: ValueKey(room.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) =>
                          ref.read(chatActionsProvider).deleteRoom(room.id),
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
                        padding: const EdgeInsets.all(14),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatRoomView(room: room),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: room.kind.color.withValues(alpha: 0.14),
                              ),
                              child: Icon(
                                room.kind.icon,
                                color: room.kind.color,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          room.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                      if (room.lastMessageAt != null)
                                        Text(
                                          DateFormat('h:mm a')
                                              .format(room.lastMessageAt!),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: context.appTheme.mutedText,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    room.lastMessagePreview ??
                                        [
                                          room.kind.label,
                                          if (room.destination != null)
                                            room.destination!,
                                          if (room.budget != null)
                                            CurrencyFormatter.formatWhole(
                                              room.budget!,
                                            ),
                                        ].join(' · '),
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
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: filtered.length,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
