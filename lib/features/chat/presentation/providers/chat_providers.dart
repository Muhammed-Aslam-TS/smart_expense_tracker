import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/models/chat_models.dart';
import '../../../../core/models/group_expense_model.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/hive_storage_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../groups/presentation/providers/group_providers.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../data/chat_repository.dart';

/// Provides the active [ChatRepository] (Firestore when configured, Hive fallback otherwise).
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (FirebaseBootstrap.isReady) {
    return FirestoreChatRepository();
  }
  return HiveChatRepository(ref.read(hiveStorageServiceProvider));
});

/// Provides the GPS location service.
final locationServiceProvider = Provider<LocationService>((ref) {
  return const LocationService();
});

/// Stores and updates the user's chat display name in Hive.
class UserDisplayNameNotifier extends Notifier<String> {
  HiveStorageService get _storage => ref.read(hiveStorageServiceProvider);

  @override
  String build() => _storage.getUserDisplayName();

  Future<void> updateName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _storage.saveUserDisplayName(trimmed);
    state = trimmed;
  }
}

final userDisplayNameProvider =
    NotifierProvider<UserDisplayNameNotifier, String>(
  UserDisplayNameNotifier.new,
);

/// Streams all chat, trip, and celebration rooms.
final chatRoomsProvider = StreamProvider<List<ChatRoomModel>>((ref) {
  return ref.watch(chatRepositoryProvider).watchRooms();
});

/// Streams messages for a specific [roomId].
final chatMessagesProvider =
    StreamProvider.family<List<ChatMessageModel>, String>((ref, roomId) {
  return ref.watch(chatRepositoryProvider).watchMessages(roomId);
});

/// Streams active live locations for a specific [roomId].
final liveLocationsProvider =
    StreamProvider.family<List<LiveLocationEntry>, String>((ref, roomId) {
  return ref.watch(chatRepositoryProvider).watchLiveLocations(roomId);
});

/// Manages live-location GPS streaming for at most one active chat/trip room.
class LiveLocationBroadcaster extends Notifier<String?> {
  StreamSubscription<LocationPoint>? _sub;
  Timer? _expiryTimer;
  String? _activeMessageId;

  @override
  String? build() {
    ref.onDispose(_cleanup);
    return null;
  }

  Future<void> _cleanup() async {
    await _sub?.cancel();
    _sub = null;
    _expiryTimer?.cancel();
    _expiryTimer = null;
  }

  /// Starts sharing live GPS coordinates in [roomId] for [duration].
  Future<void> startSharing({
    required String roomId,
    required Duration duration,
  }) async {
    await stopSharing();

    final locationService = ref.read(locationServiceProvider);
    final repo = ref.read(chatRepositoryProvider);
    final senderName = ref.read(userDisplayNameProvider);
    final userId = FirebaseBootstrap.currentUserId;

    final initialPoint = await locationService.getCurrentLocation();
    final now = DateTime.now();
    final expiresAt = now.add(duration);
    final messageId = const Uuid().v4();
    _activeMessageId = messageId;

    final message = ChatMessageModel(
      id: messageId,
      roomId: roomId,
      senderId: userId,
      senderName: senderName,
      type: ChatMessageType.liveLocation,
      createdAt: now,
      latitude: initialPoint.latitude,
      longitude: initialPoint.longitude,
      locationLabel: 'Live location (${duration.inMinutes} min)',
      liveSessionExpiresAt: expiresAt,
      isLiveActive: true,
    );

    await repo.sendMessage(message);
    await repo.upsertLiveLocation(
      roomId,
      LiveLocationEntry(
        userId: userId,
        userName: senderName,
        latitude: initialPoint.latitude,
        longitude: initialPoint.longitude,
        updatedAt: now,
        expiresAt: expiresAt,
      ),
    );

    state = roomId;

    _expiryTimer = Timer(duration, () {
      stopSharing();
    });

    _sub = locationService.watchLiveLocation().listen(
      (point) {
        repo.upsertLiveLocation(
          roomId,
          LiveLocationEntry(
            userId: userId,
            userName: senderName,
            latitude: point.latitude,
            longitude: point.longitude,
            updatedAt: DateTime.now(),
            expiresAt: expiresAt,
          ),
        );
      },
      onError: (_) => stopSharing(),
    );
  }

  /// Stops active live-location sharing cleanly.
  Future<void> stopSharing() async {
    final activeRoomId = state;
    final msgId = _activeMessageId;
    await _cleanup();
    state = null;
    _activeMessageId = null;

    if (activeRoomId != null && msgId != null) {
      await ref.read(chatRepositoryProvider).stopLiveLocation(
            roomId: activeRoomId,
            userId: FirebaseBootstrap.currentUserId,
            messageId: msgId,
          );
    }
  }
}

final liveLocationBroadcasterProvider =
    NotifierProvider<LiveLocationBroadcaster, String?>(
  LiveLocationBroadcaster.new,
);

/// Controller actions for creating rooms and sending text or location messages.
class ChatActionsController {
  ChatActionsController(this._ref);

  final Ref _ref;
  static const Uuid _uuid = Uuid();

  Future<ChatRoomModel> createRoom({
    required String title,
    required ChatRoomKind kind,
    required List<String> participants,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
    bool createLinkedExpenseGroup = false,
  }) async {
    final userName = _ref.read(userDisplayNameProvider);
    final cleanedMembers = <String>[userName];
    for (final p in participants) {
      final trimmed = p.trim();
      if (trimmed.isNotEmpty &&
          !cleanedMembers.any((m) => m.toLowerCase() == trimmed.toLowerCase())) {
        cleanedMembers.add(trimmed);
      }
    }

    String? linkedGroupId;
    if (createLinkedExpenseGroup && cleanedMembers.length >= 2) {
      final eventCategory = switch (kind) {
        ChatRoomKind.tripTravel => EventCategory.tripTravel,
        ChatRoomKind.celebration => EventCategory.celebration,
        ChatRoomKind.functionEvent => EventCategory.functionEvent,
        _ => EventCategory.general,
      };
      await _ref.read(groupListProvider.notifier).createGroup(
            name: title.trim(),
            members: cleanedMembers,
            eventCategory: eventCategory,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            budget: budget,
          );
      final groups = _ref.read(groupListProvider);
      if (groups.isNotEmpty) {
        linkedGroupId = groups.first.id;
      }
    }

    final room = ChatRoomModel(
      id: _uuid.v4(),
      title: title.trim(),
      kind: kind,
      participants: cleanedMembers,
      createdAt: DateTime.now(),
      linkedGroupId: linkedGroupId,
      destination: destination?.trim().isEmpty == true ? null : destination?.trim(),
      startDate: startDate,
      endDate: endDate,
      budget: budget,
    );

    await _ref.read(chatRepositoryProvider).saveRoom(room);
    return room;
  }

  Future<void> deleteRoom(String roomId) {
    return _ref.read(chatRepositoryProvider).deleteRoom(roomId);
  }

  Future<void> sendTextMessage({
    required String roomId,
    required String text,
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    final message = ChatMessageModel(
      id: _uuid.v4(),
      roomId: roomId,
      senderId: FirebaseBootstrap.currentUserId,
      senderName: _ref.read(userDisplayNameProvider),
      type: ChatMessageType.text,
      createdAt: DateTime.now(),
      text: cleaned,
    );
    await _ref.read(chatRepositoryProvider).sendMessage(message);
  }

  Future<void> sendCurrentLocation({required String roomId}) async {
    final point = await _ref.read(locationServiceProvider).getCurrentLocation();
    final message = ChatMessageModel(
      id: _uuid.v4(),
      roomId: roomId,
      senderId: FirebaseBootstrap.currentUserId,
      senderName: _ref.read(userDisplayNameProvider),
      type: ChatMessageType.currentLocation,
      createdAt: DateTime.now(),
      latitude: point.latitude,
      longitude: point.longitude,
      locationLabel: 'Current Location',
    );
    await _ref.read(chatRepositoryProvider).sendMessage(message);
  }
}

final chatActionsProvider = Provider<ChatActionsController>((ref) {
  return ChatActionsController(ref);
});
