import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/models/chat_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/antigravity_colors.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../groups/presentation/views/group_detail_view.dart';
import '../providers/chat_providers.dart';
import '../widgets/location_map_view.dart';

/// Interactive 1-on-1, Group, Celebration, Function, or Trip & Travel chat screen
/// supporting text messages, Current Location pins, and Live Location streaming.
class ChatRoomView extends ConsumerStatefulWidget {
  const ChatRoomView({
    super.key,
    required this.room,
  });

  final ChatRoomModel room;

  @override
  ConsumerState<ChatRoomView> createState() => _ChatRoomViewState();
}

class _ChatRoomViewState extends ConsumerState<ChatRoomView> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSendingLocation = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    await ref.read(chatActionsProvider).sendTextMessage(
          roomId: widget.room.id,
          text: text,
        );
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendCurrentLocation() async {
    setState(() => _isSendingLocation = true);
    try {
      await ref
          .read(chatActionsProvider)
          .sendCurrentLocation(roomId: widget.room.id);
      _scrollToBottom();
    } on LocationException catch (e) {
      if (mounted) _showError(e.message);
    } catch (e) {
      if (mounted) _showError('Could not fetch current location: $e');
    } finally {
      if (mounted) setState(() => _isSendingLocation = false);
    }
  }

  Future<void> _startLiveLocation(Duration duration) async {
    setState(() => _isSendingLocation = true);
    try {
      await ref.read(liveLocationBroadcasterProvider.notifier).startSharing(
            roomId: widget.room.id,
            duration: duration,
          );
      _scrollToBottom();
    } on LocationException catch (e) {
      if (mounted) _showError(e.message);
    } catch (e) {
      if (mounted) _showError('Could not start live location: $e');
    } finally {
      if (mounted) setState(() => _isSendingLocation = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showLocationOptionsSheet() {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.my_location_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Send Current Location'),
                  subtitle: const Text('Share a one-time GPS pin on the map'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _sendCurrentLocation();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.sensors_rounded,
                    color: AppColors.incomeGreen,
                  ),
                  title: const Text('Share Live Location (15 minutes)'),
                  subtitle: const Text('Updates your real-time location'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _startLiveLocation(const Duration(minutes: 15));
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.sensors_rounded,
                    color: AppColors.incomeGreen,
                  ),
                  title: const Text('Share Live Location (1 hour)'),
                  subtitle: const Text('Ideal for trips & travel meetups'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _startLiveLocation(const Duration(hours: 1));
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.sensors_rounded,
                    color: AppColors.incomeGreen,
                  ),
                  title: const Text('Share Live Location (8 hours)'),
                  subtitle: const Text('All-day journey & event tracking'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _startLiveLocation(const Duration(hours: 8));
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final room = widget.room;
    final messagesAsync = ref.watch(chatMessagesProvider(room.id));
    final liveAsync = ref.watch(liveLocationsProvider(room.id));
    final activeSharingRoomId = ref.watch(liveLocationBroadcasterProvider);
    final isSharingHere = activeSharingRoomId == room.id;
    final liveEntries = liveAsync.valueOrNull ?? const <LiveLocationEntry>[];
    final currentUserId = FirebaseBootstrap.currentUserId;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: room.kind.color.withValues(alpha: 0.14),
              ),
              child: Icon(room.kind.icon, color: room.kind.color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    room.destination != null
                        ? '${room.kind.label} · ${room.destination}'
                        : '${room.kind.label} · ${room.participants.length} members',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: context.appTheme.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (liveEntries.isNotEmpty)
            IconButton(
              tooltip: 'Open Live Map',
              icon: const Icon(
                Icons.map_rounded,
                color: AppColors.incomeGreen,
              ),
              onPressed: () {
                final first = liveEntries.first;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LiveMapScreen(
                      roomId: room.id,
                      roomTitle: room.title,
                      initialLatitude: first.latitude,
                      initialLongitude: first.longitude,
                    ),
                  ),
                );
              },
            ),
          if (room.linkedGroupId != null)
            IconButton(
              tooltip: 'Trip / Event Expenses',
              icon: Icon(
                Icons.account_balance_wallet_outlined,
                color: theme.colorScheme.primary,
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        GroupDetailView(groupId: room.linkedGroupId!),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Trip / Celebration / Function Details Bar
          if (room.isTripOrEvent &&
              (room.destination != null ||
                  room.budget != null ||
                  room.startDate != null))
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  if (room.destination != null)
                    _InfoBadge(
                      icon: Icons.place_outlined,
                      label: room.destination!,
                    ),
                  if (room.startDate != null)
                    _InfoBadge(
                      icon: Icons.date_range_rounded,
                      label: room.endDate != null &&
                              room.endDate != room.startDate
                          ? '${DateFormat('MMM d').format(room.startDate!)} - ${DateFormat('MMM d').format(room.endDate!)}'
                          : DateFormat('MMM d, yyyy').format(room.startDate!),
                    ),
                  if (room.budget != null)
                    _InfoBadge(
                      icon: Icons.savings_outlined,
                      label: 'Budget ${CurrencyFormatter.format(room.budget!)}',
                    ),
                ],
              ),
            ),

          // Live Location Sharing Active Banner
          if (isSharingHere || liveEntries.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.incomeGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.incomeGreen.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.sensors_rounded,
                    size: 18,
                    color: AppColors.incomeGreen,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      liveEntries.isNotEmpty
                          ? '${liveEntries.length} sharing live location'
                          : 'Live location active',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.incomeGreen,
                      ),
                    ),
                  ),
                  if (liveEntries.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        final first = liveEntries.first;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LiveMapScreen(
                              roomId: room.id,
                              roomTitle: room.title,
                              initialLatitude: first.latitude,
                              initialLongitude: first.longitude,
                            ),
                          ),
                        );
                      },
                      child: const Text('View Map'),
                    ),
                  if (isSharingHere)
                    TextButton(
                      onPressed: () => ref
                          .read(liveLocationBroadcasterProvider.notifier)
                          .stopSharing(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.expenseRed,
                      ),
                      child: const Text('Stop'),
                    ),
                ],
              ),
            ),

          // Message Feed
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        'Start chatting, plan your ${room.kind.label.toLowerCase()}, '
                        'or tap the location pin to share your current or live location.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: context.appTheme.mutedText,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  physics: AppTheme.scrollPhysics,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.senderId == currentUserId;
                    return _MessageBubble(
                      message: msg,
                      isMe: isMe,
                      onOpenMap: () {
                        if (!msg.hasCoordinates) return;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LiveMapScreen(
                              roomId: room.id,
                              roomTitle: room.title,
                              initialLatitude: msg.latitude!,
                              initialLongitude: msg.longitude!,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),

          // Composer Bar
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Share Current or Live Location',
                    onPressed:
                        _isSendingLocation ? null : _showLocationOptionsSheet,
                    icon: _isSendingLocation
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.location_on_rounded,
                            color: theme.colorScheme.primary,
                          ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendText(),
                      decoration: const InputDecoration(
                        hintText: 'Message...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sendText,
                    icon: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelMedium,
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.onOpenMap,
  });

  final ChatMessageModel message;
  final bool isMe;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = DateFormat('h:mm a').format(message.createdAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 3),
                child: Text(
                  message.senderName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.appTheme.mutedText,
                  ),
                ),
              ),
            if (message.hasCoordinates)
              InlineLocationMapCard(
                latitude: message.latitude!,
                longitude: message.longitude!,
                title: message.type == ChatMessageType.liveLocation
                    ? (message.isLiveStillValid
                        ? 'Live Location (Active)'
                        : 'Live Location (Ended)')
                    : (message.locationLabel ?? 'Current Location'),
                isLive: message.isLiveStillValid,
                onTap: onOpenMap,
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isMe
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: isMe
                      ? null
                      : Border.all(color: theme.colorScheme.outline),
                ),
                child: Text(
                  message.text ?? '',
                  style: TextStyle(
                    fontSize: 14,
                    color: isMe
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: context.appTheme.mutedText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
