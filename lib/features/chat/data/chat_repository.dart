import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/chat_models.dart';
import '../../../core/services/hive_storage_service.dart';

/// Contract for real-time 1-on-1 / group / trip chat and live location sync.
abstract class ChatRepository {
  Stream<List<ChatRoomModel>> watchRooms();
  Future<void> saveRoom(ChatRoomModel room);
  Future<void> deleteRoom(String roomId);

  Stream<List<ChatMessageModel>> watchMessages(String roomId);
  Future<void> sendMessage(ChatMessageModel message);

  Stream<List<LiveLocationEntry>> watchLiveLocations(String roomId);
  Future<void> upsertLiveLocation(String roomId, LiveLocationEntry entry);
  Future<void> stopLiveLocation({
    required String roomId,
    required String userId,
    required String messageId,
  });
}

/// Real-time Cloud Firestore implementation for multi-device chat & live location.
class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _roomsCol =>
      _firestore.collection('chat_rooms');

  @override
  Stream<List<ChatRoomModel>> watchRooms() {
    return _roomsCol
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      final rooms = snap.docs
          .map((doc) => ChatRoomModel.fromFirestore(doc.data()))
          .toList()
        ..sort((a, b) => (b.lastMessageAt ?? b.createdAt)
            .compareTo(a.lastMessageAt ?? a.createdAt));
      return rooms;
    });
  }

  @override
  Future<void> saveRoom(ChatRoomModel room) async {
    await _roomsCol.doc(room.id).set(room.toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteRoom(String roomId) async {
    await _roomsCol.doc(roomId).delete();
  }

  @override
  Stream<List<ChatMessageModel>> watchMessages(String roomId) {
    return _roomsCol
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => ChatMessageModel.fromFirestore(doc.data()))
          .toList(growable: false);
    });
  }

  @override
  Future<void> sendMessage(ChatMessageModel message) async {
    final roomRef = _roomsCol.doc(message.roomId);
    await roomRef
        .collection('messages')
        .doc(message.id)
        .set(message.toFirestore());

    final preview = switch (message.type) {
      ChatMessageType.text => message.text ?? '',
      ChatMessageType.currentLocation => 'Shared current location',
      ChatMessageType.liveLocation => 'Sharing live location',
    };

    await roomRef.set(
      {
        'lastMessagePreview': preview,
        'lastMessageAt': Timestamp.fromDate(message.createdAt),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Stream<List<LiveLocationEntry>> watchLiveLocations(String roomId) {
    return _roomsCol
        .doc(roomId)
        .collection('live_locations')
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => LiveLocationEntry.fromFirestore(doc.data()))
          .where((entry) => entry.isActive)
          .toList(growable: false);
    });
  }

  @override
  Future<void> upsertLiveLocation(String roomId, LiveLocationEntry entry) async {
    await _roomsCol
        .doc(roomId)
        .collection('live_locations')
        .doc(entry.userId)
        .set(entry.toFirestore());
  }

  @override
  Future<void> stopLiveLocation({
    required String roomId,
    required String userId,
    required String messageId,
  }) async {
    final roomRef = _roomsCol.doc(roomId);
    await roomRef.collection('live_locations').doc(userId).delete();
    await roomRef
        .collection('messages')
        .doc(messageId)
        .set({'isLiveActive': false}, SetOptions(merge: true));
  }
}

/// Offline Hive implementation used on Linux desktop or until `flutterfire configure`
/// is executed, keeping the exact same reactive streams and API.
class HiveChatRepository implements ChatRepository {
  HiveChatRepository(this._storage);

  final HiveStorageService _storage;
  final Map<String, Map<String, LiveLocationEntry>> _liveCache = {};
  final StreamController<String> _liveUpdates =
      StreamController<String>.broadcast();

  @override
  Stream<List<ChatRoomModel>> watchRooms() async* {
    yield _storage.getAllChatRooms();
    await for (final _ in _storage.watchChatRooms()) {
      yield _storage.getAllChatRooms();
    }
  }

  @override
  Future<void> saveRoom(ChatRoomModel room) => _storage.saveChatRoom(room);

  @override
  Future<void> deleteRoom(String roomId) async {
    _liveCache.remove(roomId);
    await _storage.deleteChatRoom(roomId);
  }

  @override
  Stream<List<ChatMessageModel>> watchMessages(String roomId) async* {
    yield _storage.getMessagesForRoom(roomId);
    await for (final _ in _storage.watchChatMessages()) {
      yield _storage.getMessagesForRoom(roomId);
    }
  }

  @override
  Future<void> sendMessage(ChatMessageModel message) async {
    await _storage.saveChatMessage(message);

    final rooms = _storage.getAllChatRooms();
    final idx = rooms.indexWhere((r) => r.id == message.roomId);
    if (idx != -1) {
      final preview = switch (message.type) {
        ChatMessageType.text => message.text ?? '',
        ChatMessageType.currentLocation => 'Shared current location',
        ChatMessageType.liveLocation => 'Sharing live location',
      };
      await _storage.saveChatRoom(
        rooms[idx].copyWith(
          lastMessagePreview: preview,
          lastMessageAt: message.createdAt,
        ),
      );
    }
  }

  @override
  Stream<List<LiveLocationEntry>> watchLiveLocations(String roomId) async* {
    List<LiveLocationEntry> activeEntries() =>
        (_liveCache[roomId]?.values ?? const <LiveLocationEntry>[])
            .where((e) => e.isActive)
            .toList(growable: false);

    yield activeEntries();
    await for (final updatedRoom in _liveUpdates.stream) {
      if (updatedRoom == roomId) {
        yield activeEntries();
      }
    }
  }

  @override
  Future<void> upsertLiveLocation(String roomId, LiveLocationEntry entry) async {
    final map = _liveCache.putIfAbsent(roomId, () => {});
    map[entry.userId] = entry;
    _liveUpdates.add(roomId);
  }

  @override
  Future<void> stopLiveLocation({
    required String roomId,
    required String userId,
    required String messageId,
  }) async {
    _liveCache[roomId]?.remove(userId);
    _liveUpdates.add(roomId);

    final msgs = _storage.getMessagesForRoom(roomId);
    final idx = msgs.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      await _storage.saveChatMessage(msgs[idx].copyWith(isLiveActive: false));
    }
  }
}
