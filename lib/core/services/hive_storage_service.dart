import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../models/chat_models.dart';
import '../models/group_expense_model.dart';
import '../models/transaction_model.dart';

/// Encapsulates Hive initialization, TypeAdapter registration, transaction CRUD,
/// and theme mode persistence. Starts completely empty with no static data.
class HiveStorageService {
  static bool _isInitialized = false;

  static const String _legacySeedKey = 'has_seeded_initial_data';
  static const Set<String> _legacySeedNotes = {
    'Monthly Product Design Salary',
    'Freelance UI Kit Consulting',
    'Oat latte & croissant at Blue Bottle',
    'Uber ride to downtown studio',
    'Mechanical keyboard keycaps on Amazon',
    'Sushi dinner with team',
    'Gigabit Fiber Internet Bill',
    'Spotify & Cinema IMAX ticket',
    'Monthly gym membership renewal',
  };

  Box<TransactionModel> get _transactionsBox =>
      Hive.box<TransactionModel>(AppConstants.transactionsBoxName);

  Box<dynamic> get _settingsBox =>
      Hive.box<dynamic>(AppConstants.settingsBoxName);

  Box<ExpenseGroupModel> get _groupsBox =>
      Hive.box<ExpenseGroupModel>(AppConstants.groupsBoxName);

  Box<ChatRoomModel> get _chatRoomsBox =>
      Hive.box<ChatRoomModel>(AppConstants.chatRoomsBoxName);

  Box<ChatMessageModel> get _chatMessagesBox =>
      Hive.box<ChatMessageModel>(AppConstants.chatMessagesBoxName);

  /// Initializes Hive and opens required boxes. Safe to call multiple times.
  static Future<void> init() async {
    if (_isInitialized) return;

    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(TransactionCategoryAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(TransactionTypeAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(ExpenseGroupModelAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(GroupExpenseItemAdapter());
    }
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(ChatRoomModelAdapter());
    }
    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(ChatMessageModelAdapter());
    }

    await Hive.openBox<TransactionModel>(AppConstants.transactionsBoxName);
    await Hive.openBox<dynamic>(AppConstants.settingsBoxName);
    await Hive.openBox<ExpenseGroupModel>(AppConstants.groupsBoxName);
    await Hive.openBox<ChatRoomModel>(AppConstants.chatRoomsBoxName);
    await Hive.openBox<ChatMessageModel>(AppConstants.chatMessagesBoxName);
    await _purgeLegacySeededTransactions();
    _isInitialized = true;
  }

  /// One-time cleanup that removes any dummy transactions persisted by an
  /// earlier build while keeping any transactions created by the user.
  static Future<void> _purgeLegacySeededTransactions() async {
    final settingsBox = Hive.box<dynamic>(AppConstants.settingsBoxName);
    final transactionsBox =
        Hive.box<TransactionModel>(AppConstants.transactionsBoxName);

    final hadLegacySeed = (settingsBox.get(_legacySeedKey) as bool?) ?? false;
    if (!hadLegacySeed && transactionsBox.isEmpty) return;

    final keysToDelete = <dynamic>[];
    for (final entry in transactionsBox.toMap().entries) {
      if (_legacySeedNotes.contains(entry.value.note)) {
        keysToDelete.add(entry.key);
      }
    }

    if (keysToDelete.isNotEmpty) {
      await transactionsBox.deleteAll(keysToDelete);
    }
    if (settingsBox.containsKey(_legacySeedKey)) {
      await settingsBox.delete(_legacySeedKey);
    }
  }

  /// Reads all stored transactions sorted newest-first.
  List<TransactionModel> getAllTransactions() {
    final items = _transactionsBox.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  /// Inserts or updates a transaction in Hive by its [TransactionModel.id].
  Future<void> saveTransaction(TransactionModel transaction) async {
    await _transactionsBox.put(transaction.id, transaction);
  }

  /// Deletes a transaction by its [id].
  Future<void> deleteTransaction(String id) async {
    await _transactionsBox.delete(id);
  }

  /// Deletes all transactions from Hive.
  Future<void> clearAllTransactions() async {
    await _transactionsBox.clear();
  }

  /// Reads all stored expense groups sorted newest-first.
  List<ExpenseGroupModel> getAllGroups() {
    final groups = _groupsBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return groups;
  }

  /// Inserts or updates an [ExpenseGroupModel] in Hive.
  Future<void> saveGroup(ExpenseGroupModel group) async {
    await _groupsBox.put(group.id, group);
  }

  /// Deletes an expense group by its [id].
  Future<void> deleteGroup(String id) async {
    await _groupsBox.delete(id);
  }

  /// Reads all stored chat rooms sorted by latest activity first.
  List<ChatRoomModel> getAllChatRooms() {
    final rooms = _chatRoomsBox.values.toList()
      ..sort((a, b) => (b.lastMessageAt ?? b.createdAt)
          .compareTo(a.lastMessageAt ?? a.createdAt));
    return rooms;
  }

  /// Inserts or updates a [ChatRoomModel] in Hive.
  Future<void> saveChatRoom(ChatRoomModel room) async {
    await _chatRoomsBox.put(room.id, room);
  }

  /// Deletes a chat room and all its messages from Hive.
  Future<void> deleteChatRoom(String roomId) async {
    await _chatRoomsBox.delete(roomId);
    final keysToDelete = _chatMessagesBox
        .toMap()
        .entries
        .where((e) => e.value.roomId == roomId)
        .map((e) => e.key)
        .toList(growable: false);
    if (keysToDelete.isNotEmpty) {
      await _chatMessagesBox.deleteAll(keysToDelete);
    }
  }

  /// Reads messages for [roomId] sorted oldest-first for chat display.
  List<ChatMessageModel> getMessagesForRoom(String roomId) {
    final msgs = _chatMessagesBox.values
        .where((m) => m.roomId == roomId)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return msgs;
  }

  /// Inserts or updates a [ChatMessageModel] in Hive.
  Future<void> saveChatMessage(ChatMessageModel message) async {
    await _chatMessagesBox.put(message.id, message);
  }

  /// Reactive stream of chat room box changes.
  Stream<BoxEvent> watchChatRooms() => _chatRoomsBox.watch();

  /// Reactive stream of chat message box changes.
  Stream<BoxEvent> watchChatMessages() => _chatMessagesBox.watch();

  /// Reads the user's display name for chats, defaulting to `'You'`.
  String getUserDisplayName() {
    final stored = _settingsBox.get(AppConstants.userDisplayNameKey) as String?;
    return (stored == null || stored.trim().isEmpty) ? 'You' : stored.trim();
  }

  /// Persists the user's display name for chats.
  Future<void> saveUserDisplayName(String name) async {
    final cleaned = name.trim();
    if (cleaned.isNotEmpty) {
      await _settingsBox.put(AppConstants.userDisplayNameKey, cleaned);
    }
  }

  /// Reads the saved [ThemeMode], defaulting to [ThemeMode.light].
  ThemeMode getThemeMode() {
    final stored = _settingsBox.get(AppConstants.themeModeKey) as String?;
    switch (stored) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  /// Persists the selected [ThemeMode] to Hive.
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _settingsBox.put(
      AppConstants.themeModeKey,
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
