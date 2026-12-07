import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

/// Type of conversation: 1-on-1 direct chat, Trip & Travel, Celebration, Function, or Group.
enum ChatRoomKind {
  direct,
  tripTravel,
  celebration,
  functionEvent,
  group;

  String get label {
    switch (this) {
      case ChatRoomKind.direct:
        return '1-on-1 Chat';
      case ChatRoomKind.tripTravel:
        return 'Trip & Travel';
      case ChatRoomKind.celebration:
        return 'Celebration';
      case ChatRoomKind.functionEvent:
        return 'Function';
      case ChatRoomKind.group:
        return 'Group Chat';
    }
  }

  IconData get icon {
    switch (this) {
      case ChatRoomKind.direct:
        return Icons.person_rounded;
      case ChatRoomKind.tripTravel:
        return Icons.flight_takeoff_rounded;
      case ChatRoomKind.celebration:
        return Icons.celebration_rounded;
      case ChatRoomKind.functionEvent:
        return Icons.event_rounded;
      case ChatRoomKind.group:
        return Icons.group_rounded;
    }
  }

  Color get color {
    switch (this) {
      case ChatRoomKind.direct:
        return const Color(0xFF3B82F6);
      case ChatRoomKind.tripTravel:
        return const Color(0xFF06B6D4);
      case ChatRoomKind.celebration:
        return const Color(0xFFF43F5E);
      case ChatRoomKind.functionEvent:
        return const Color(0xFF8B5CF6);
      case ChatRoomKind.group:
        return const Color(0xFF10B981);
    }
  }
}

/// Message payload type inside a chat room.
enum ChatMessageType {
  text,
  currentLocation,
  liveLocation,
}

/// Active live-location pin shared by a participant in a chat/trip room.
@immutable
class LiveLocationEntry {
  const LiveLocationEntry({
    required this.userId,
    required this.userName,
    required this.latitude,
    required this.longitude,
    required this.updatedAt,
    required this.expiresAt,
  });

  final String userId;
  final String userName;
  final double latitude;
  final double longitude;
  final DateTime updatedAt;
  final DateTime expiresAt;

  bool get isActive => DateTime.now().isBefore(expiresAt);

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'userName': userName,
        'latitude': latitude,
        'longitude': longitude,
        'updatedAt': Timestamp.fromDate(updatedAt),
        'expiresAt': Timestamp.fromDate(expiresAt),
      };

  factory LiveLocationEntry.fromFirestore(Map<String, dynamic> map) {
    return LiveLocationEntry(
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? 'Member',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (map['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Chat room model supporting 1-on-1, Trips & Travels, Celebrations, and Functions.
@immutable
@HiveType(typeId: 5)
class ChatRoomModel {
  const ChatRoomModel({
    required this.id,
    required this.title,
    required this.kind,
    required this.participants,
    required this.createdAt,
    this.linkedGroupId,
    this.destination,
    this.startDate,
    this.endDate,
    this.budget,
    this.lastMessagePreview,
    this.lastMessageAt,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final ChatRoomKind kind;

  @HiveField(3)
  final List<String> participants;

  @HiveField(4)
  final DateTime createdAt;

  @HiveField(5)
  final String? linkedGroupId;

  @HiveField(6)
  final String? destination;

  @HiveField(7)
  final DateTime? startDate;

  @HiveField(8)
  final DateTime? endDate;

  @HiveField(9)
  final double? budget;

  @HiveField(10)
  final String? lastMessagePreview;

  @HiveField(11)
  final DateTime? lastMessageAt;

  bool get isTripOrEvent =>
      kind == ChatRoomKind.tripTravel ||
      kind == ChatRoomKind.celebration ||
      kind == ChatRoomKind.functionEvent;

  ChatRoomModel copyWith({
    String? id,
    String? title,
    ChatRoomKind? kind,
    List<String>? participants,
    DateTime? createdAt,
    String? linkedGroupId,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
  }) {
    return ChatRoomModel(
      id: id ?? this.id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      participants: participants ?? this.participants,
      createdAt: createdAt ?? this.createdAt,
      linkedGroupId: linkedGroupId ?? this.linkedGroupId,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      budget: budget ?? this.budget,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'title': title,
        'kind': kind.name,
        'participants': participants,
        'createdAt': Timestamp.fromDate(createdAt),
        'linkedGroupId': linkedGroupId,
        'destination': destination,
        'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
        'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
        'budget': budget,
        'lastMessagePreview': lastMessagePreview,
        'lastMessageAt':
            lastMessageAt != null ? Timestamp.fromDate(lastMessageAt!) : null,
      };

  factory ChatRoomModel.fromFirestore(Map<String, dynamic> map) {
    final kindName = map['kind'] as String? ?? ChatRoomKind.group.name;
    final parsedKind = ChatRoomKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => ChatRoomKind.group,
    );

    return ChatRoomModel(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'Chat',
      kind: parsedKind,
      participants:
          (map['participants'] as List?)?.cast<String>() ?? const [],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      linkedGroupId: map['linkedGroupId'] as String?,
      destination: map['destination'] as String?,
      startDate: (map['startDate'] as Timestamp?)?.toDate(),
      endDate: (map['endDate'] as Timestamp?)?.toDate(),
      budget: (map['budget'] as num?)?.toDouble(),
      lastMessagePreview: map['lastMessagePreview'] as String?,
      lastMessageAt: (map['lastMessageAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Chat message supporting text, one-shot current location, and live location sharing.
@immutable
@HiveType(typeId: 6)
class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.type,
    required this.createdAt,
    this.text,
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.liveSessionExpiresAt,
    this.isLiveActive = false,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String roomId;

  @HiveField(2)
  final String senderId;

  @HiveField(3)
  final String senderName;

  @HiveField(4)
  final ChatMessageType type;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  final String? text;

  @HiveField(7)
  final double? latitude;

  @HiveField(8)
  final double? longitude;

  @HiveField(9)
  final String? locationLabel;

  @HiveField(10)
  final DateTime? liveSessionExpiresAt;

  @HiveField(11)
  final bool isLiveActive;

  bool get hasCoordinates => latitude != null && longitude != null;

  bool get isLiveStillValid =>
      type == ChatMessageType.liveLocation &&
      isLiveActive &&
      liveSessionExpiresAt != null &&
      DateTime.now().isBefore(liveSessionExpiresAt!);

  ChatMessageModel copyWith({
    String? id,
    String? roomId,
    String? senderId,
    String? senderName,
    ChatMessageType? type,
    DateTime? createdAt,
    String? text,
    double? latitude,
    double? longitude,
    String? locationLabel,
    DateTime? liveSessionExpiresAt,
    bool? isLiveActive,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      text: text ?? this.text,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      liveSessionExpiresAt: liveSessionExpiresAt ?? this.liveSessionExpiresAt,
      isLiveActive: isLiveActive ?? this.isLiveActive,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'roomId': roomId,
        'senderId': senderId,
        'senderName': senderName,
        'type': type.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'text': text,
        'latitude': latitude,
        'longitude': longitude,
        'locationLabel': locationLabel,
        'liveSessionExpiresAt': liveSessionExpiresAt != null
            ? Timestamp.fromDate(liveSessionExpiresAt!)
            : null,
        'isLiveActive': isLiveActive,
      };

  factory ChatMessageModel.fromFirestore(Map<String, dynamic> map) {
    final typeName = map['type'] as String? ?? ChatMessageType.text.name;
    final parsedType = ChatMessageType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => ChatMessageType.text,
    );

    return ChatMessageModel(
      id: map['id'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? 'Member',
      type: parsedType,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      text: map['text'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      locationLabel: map['locationLabel'] as String?,
      liveSessionExpiresAt:
          (map['liveSessionExpiresAt'] as Timestamp?)?.toDate(),
      isLiveActive: (map['isLiveActive'] as bool?) ?? false,
    );
  }
}

/// Binary Hive adapter for [ChatRoomModel] (typeId: 5).
class ChatRoomModelAdapter extends TypeAdapter<ChatRoomModel> {
  @override
  final int typeId = 5;

  @override
  ChatRoomModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final kindIndex = (fields[2] as int?) ?? 0;
    final kind = (kindIndex >= 0 && kindIndex < ChatRoomKind.values.length)
        ? ChatRoomKind.values[kindIndex]
        : ChatRoomKind.group;

    return ChatRoomModel(
      id: fields[0] as String,
      title: fields[1] as String,
      kind: kind,
      participants: (fields[3] as List).cast<String>(),
      createdAt: fields[4] as DateTime,
      linkedGroupId: fields[5] as String?,
      destination: fields[6] as String?,
      startDate: fields[7] as DateTime?,
      endDate: fields[8] as DateTime?,
      budget: (fields[9] as num?)?.toDouble(),
      lastMessagePreview: fields[10] as String?,
      lastMessageAt: fields[11] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, ChatRoomModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.kind.index)
      ..writeByte(3)
      ..write(obj.participants)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.linkedGroupId)
      ..writeByte(6)
      ..write(obj.destination)
      ..writeByte(7)
      ..write(obj.startDate)
      ..writeByte(8)
      ..write(obj.endDate)
      ..writeByte(9)
      ..write(obj.budget)
      ..writeByte(10)
      ..write(obj.lastMessagePreview)
      ..writeByte(11)
      ..write(obj.lastMessageAt);
  }
}

/// Binary Hive adapter for [ChatMessageModel] (typeId: 6).
class ChatMessageModelAdapter extends TypeAdapter<ChatMessageModel> {
  @override
  final int typeId = 6;

  @override
  ChatMessageModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final typeIndex = (fields[4] as int?) ?? 0;
    final msgType =
        (typeIndex >= 0 && typeIndex < ChatMessageType.values.length)
            ? ChatMessageType.values[typeIndex]
            : ChatMessageType.text;

    return ChatMessageModel(
      id: fields[0] as String,
      roomId: fields[1] as String,
      senderId: fields[2] as String,
      senderName: fields[3] as String,
      type: msgType,
      createdAt: fields[5] as DateTime,
      text: fields[6] as String?,
      latitude: (fields[7] as num?)?.toDouble(),
      longitude: (fields[8] as num?)?.toDouble(),
      locationLabel: fields[9] as String?,
      liveSessionExpiresAt: fields[10] as DateTime?,
      isLiveActive: (fields[11] as bool?) ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, ChatMessageModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.roomId)
      ..writeByte(2)
      ..write(obj.senderId)
      ..writeByte(3)
      ..write(obj.senderName)
      ..writeByte(4)
      ..write(obj.type.index)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.text)
      ..writeByte(7)
      ..write(obj.latitude)
      ..writeByte(8)
      ..write(obj.longitude)
      ..writeByte(9)
      ..write(obj.locationLabel)
      ..writeByte(10)
      ..write(obj.liveSessionExpiresAt)
      ..writeByte(11)
      ..write(obj.isLiveActive);
  }
}
