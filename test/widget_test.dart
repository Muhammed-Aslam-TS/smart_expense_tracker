import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_expense_tracker/app.dart';
import 'package:smart_expense_tracker/core/constants/app_constants.dart';
import 'package:smart_expense_tracker/core/models/chat_models.dart';
import 'package:smart_expense_tracker/core/models/group_expense_model.dart';
import 'package:smart_expense_tracker/core/models/transaction_category.dart';
import 'package:smart_expense_tracker/core/models/transaction_model.dart';
import 'package:smart_expense_tracker/core/services/hive_storage_service.dart';
import 'package:smart_expense_tracker/core/services/location_service.dart';
import 'package:smart_expense_tracker/core/utils/currency_formatter.dart';
import 'package:smart_expense_tracker/features/chat/presentation/providers/chat_providers.dart';
import 'package:smart_expense_tracker/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:smart_expense_tracker/features/groups/presentation/providers/group_providers.dart';
import 'package:smart_expense_tracker/features/transactions/presentation/providers/transaction_providers.dart';

/// In-memory storage double for fast, deterministic widget tests without disk I/O.
class _InMemoryStorageService extends HiveStorageService {
  final List<TransactionModel> _items = [];
  final List<ExpenseGroupModel> _groups = [];
  final List<ChatRoomModel> _rooms = [];
  final List<ChatMessageModel> _messages = [];
  final StreamController<BoxEvent> _roomEvents =
      StreamController<BoxEvent>.broadcast();
  final StreamController<BoxEvent> _msgEvents =
      StreamController<BoxEvent>.broadcast();
  ThemeMode _themeMode = ThemeMode.light;
  String _userName = 'You';

  @override
  List<TransactionModel> getAllTransactions() {
    return List<TransactionModel>.from(_items)
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<void> saveTransaction(TransactionModel transaction) async {
    _items.removeWhere((t) => t.id == transaction.id);
    _items.add(transaction);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _items.removeWhere((t) => t.id == id);
  }

  @override
  Future<void> clearAllTransactions() async {
    _items.clear();
  }

  @override
  List<ExpenseGroupModel> getAllGroups() {
    return List<ExpenseGroupModel>.from(_groups)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> saveGroup(ExpenseGroupModel group) async {
    final index = _groups.indexWhere((g) => g.id == group.id);
    if (index == -1) {
      _groups.add(group);
    } else {
      _groups[index] = group;
    }
  }

  @override
  Future<void> deleteGroup(String id) async {
    _groups.removeWhere((g) => g.id == id);
  }

  @override
  List<ChatRoomModel> getAllChatRooms() {
    return List<ChatRoomModel>.from(_rooms)
      ..sort((a, b) => (b.lastMessageAt ?? b.createdAt)
          .compareTo(a.lastMessageAt ?? a.createdAt));
  }

  @override
  Future<void> saveChatRoom(ChatRoomModel room) async {
    final index = _rooms.indexWhere((r) => r.id == room.id);
    if (index == -1) {
      _rooms.add(room);
    } else {
      _rooms[index] = room;
    }
    _roomEvents.add(BoxEvent(room.id, room, false));
  }

  @override
  Future<void> deleteChatRoom(String roomId) async {
    _rooms.removeWhere((r) => r.id == roomId);
    _messages.removeWhere((m) => m.roomId == roomId);
    _roomEvents.add(BoxEvent(roomId, null, true));
  }

  @override
  List<ChatMessageModel> getMessagesForRoom(String roomId) {
    return _messages.where((m) => m.roomId == roomId).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> saveChatMessage(ChatMessageModel message) async {
    final index = _messages.indexWhere((m) => m.id == message.id);
    if (index == -1) {
      _messages.add(message);
    } else {
      _messages[index] = message;
    }
    _msgEvents.add(BoxEvent(message.id, message, false));
  }

  @override
  Stream<BoxEvent> watchChatRooms() => _roomEvents.stream;

  @override
  Stream<BoxEvent> watchChatMessages() => _msgEvents.stream;

  @override
  ThemeMode getThemeMode() => _themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }

  @override
  String getUserDisplayName() => _userName;

  @override
  Future<void> saveUserDisplayName(String name) async {
    _userName = name;
  }
}

/// Deterministic GPS double for verifying Current & Live location messages in tests.
class _FakeLocationService extends LocationService {
  const _FakeLocationService();

  @override
  Future<LocationPoint> getCurrentLocation() async {
    return const LocationPoint(latitude: 15.2993, longitude: 74.1240);
  }

  @override
  Stream<LocationPoint> watchLiveLocation() {
    return Stream.value(
      const LocationPoint(latitude: 15.3001, longitude: 74.1255),
    );
  }
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('CurrencyFormatter', () {
    test('formats Indian Rupees using en_IN grouping', () {
      expect(CurrencyFormatter.format(125000), '₹1,25,000.00');
      expect(CurrencyFormatter.format(25.5), '₹25.50');
      expect(CurrencyFormatter.formatWhole(1500), '₹1,500');
    });
  });

  group('Hive & Riverpod unit tests', () {
    late Directory tempDir;

    setUpAll(() async {
      tempDir = await Directory.systemTemp.createTemp('expense_hive_test_');
      Hive.init(tempDir.path);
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
    });

    tearDown(() async {
      await Hive.box<TransactionModel>(AppConstants.transactionsBoxName).clear();
      await Hive.box<dynamic>(AppConstants.settingsBoxName).clear();
      await Hive.box<ExpenseGroupModel>(AppConstants.groupsBoxName).clear();
      await Hive.box<ChatRoomModel>(AppConstants.chatRoomsBoxName).clear();
      await Hive.box<ChatMessageModel>(AppConstants.chatMessagesBoxName).clear();
    });

    tearDownAll(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('starts completely empty with no static data', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(transactionListProvider), isEmpty);
      expect(container.read(groupListProvider), isEmpty);

      final summary = container.read(monthlySummaryProvider);
      expect(summary.totalBalance, 0);
      expect(summary.totalIncome, 0);
      expect(summary.totalExpenses, 0);
    });

    test('persists transactions in Hive and computes Riverpod totals & charts',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(transactionListProvider.notifier);
      final now = DateTime.now();

      await notifier.addTransaction(
        amount: 2000.0,
        category: TransactionCategory.salary,
        type: TransactionType.income,
        date: now,
        note: 'Salary',
      );
      await notifier.addTransaction(
        amount: 45.0,
        category: TransactionCategory.food,
        type: TransactionType.expense,
        date: now,
        note: 'Lunch',
      );
      await notifier.addTransaction(
        amount: 30.0,
        category: TransactionCategory.transport,
        type: TransactionType.expense,
        date: now,
        note: 'Taxi',
      );

      final summary = container.read(monthlySummaryProvider);
      expect(summary.totalIncome, 2000.0);
      expect(summary.totalExpenses, 75.0);
      expect(summary.totalBalance, 1925.0);

      final trend = container.read(weeklySpendingTrendProvider);
      expect(trend.length, 7);
      expect(trend.last.amount, 75.0);

      final breakdown = container.read(categoryBreakdownProvider);
      expect(breakdown.length, 2);
      expect(breakdown.first.category, TransactionCategory.food);
      expect(breakdown.first.percentage, closeTo(60.0, 0.01));

      await notifier.clearAllTransactions();
      expect(container.read(transactionListProvider), isEmpty);
      expect(container.read(monthlySummaryProvider).totalBalance, 0);
    });

    test('creates groups, splits expenses, and computes settlements', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final groupNotifier = container.read(groupListProvider.notifier);
      await groupNotifier.createGroup(
        name: 'Goa Trip',
        members: const ['You', 'Rahul', 'Ananya'],
        eventCategory: EventCategory.tripTravel,
        destination: 'Goa',
        budget: 15000,
      );

      var groups = container.read(groupListProvider);
      expect(groups.length, 1);
      final groupId = groups.first.id;
      expect(groups.first.eventCategory, EventCategory.tripTravel);
      expect(groups.first.destination, 'Goa');

      await groupNotifier.addGroupExpense(
        groupId: groupId,
        title: 'Dinner',
        amount: 900.0,
        paidBy: 'You',
        splitAmong: const ['You', 'Rahul', 'Ananya'],
        date: DateTime.now(),
      );

      groups = container.read(groupListProvider);
      final updated = groups.first;
      expect(updated.totalSpend, 900.0);
      expect(updated.settlements.length, 2);
      expect(updated.settlements.every((s) => s.toMember == 'You'), isTrue);
      expect(updated.settlements.every((s) => s.amount == 300.0), isTrue);

      await groupNotifier.deleteGroup(groupId);
      expect(container.read(groupListProvider), isEmpty);
    });

    test(
        'creates Trip & Travel chat, links expense group, sends text, current location, and live location',
        () async {
      final container = ProviderContainer(
        overrides: [
          locationServiceProvider.overrideWithValue(const _FakeLocationService()),
        ],
      );
      addTearDown(container.dispose);

      final room = await container.read(chatActionsProvider).createRoom(
            title: 'Goa Road Trip',
            kind: ChatRoomKind.tripTravel,
            participants: const ['Rahul', 'Ananya'],
            destination: 'North Goa',
            budget: 20000,
            createLinkedExpenseGroup: true,
          );

      expect(room.linkedGroupId, isNotNull);
      expect(container.read(groupListProvider).length, 1);

      await container.read(chatActionsProvider).sendTextMessage(
            roomId: room.id,
            text: 'Leaving at 7 AM!',
          );
      await container.read(chatActionsProvider).sendCurrentLocation(
            roomId: room.id,
          );
      await container.read(liveLocationBroadcasterProvider.notifier).startSharing(
            roomId: room.id,
            duration: const Duration(minutes: 15),
          );

      final storage = container.read(hiveStorageServiceProvider);
      final msgs = storage.getMessagesForRoom(room.id);
      expect(msgs.length, 3);
      expect(msgs[0].type, ChatMessageType.text);
      expect(msgs[1].type, ChatMessageType.currentLocation);
      expect(msgs[1].latitude, 15.2993);
      expect(msgs[2].type, ChatMessageType.liveLocation);
      expect(msgs[2].isLiveActive, isTrue);

      await container.read(liveLocationBroadcasterProvider.notifier).stopSharing();
      expect(container.read(liveLocationBroadcasterProvider), isNull);
    });

    test('toggles and persists Light and Dark mode in Hive', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.light);

      await container.read(themeModeProvider.notifier).toggle();
      expect(container.read(themeModeProvider), ThemeMode.dark);

      await container.read(themeModeProvider.notifier).toggle();
      expect(container.read(themeModeProvider), ThemeMode.light);
    });
  });

  group('UI Widget tests', () {
    testWidgets(
        'renders Rupee dashboard, adds transaction, and navigates to Groups & Chats',
        (tester) async {
      final memoryStorage = _InMemoryStorageService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hiveStorageServiceProvider.overrideWithValue(memoryStorage),
          ],
          child: const SmartExpenseApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Expense Tracker'), findsOneWidget);
      expect(find.text('₹0.00'), findsNWidgets(3));

      // Toggle Light -> Dark mode
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);

      // Open Add Transaction sheet & add ₹25.50 Lunch
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.enterText(find.byType(TextFormField).first, '25.50');
      await tester.enterText(find.byType(TextFormField).last, 'Lunch');
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('-₹25.50'), findsNWidgets(2));
      expect(find.text('₹25.50'), findsOneWidget);

      // Switch to Groups tab
      await tester.tap(find.byIcon(Icons.group_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Group Expenses'), findsOneWidget);

      // Switch to Chats tab
      await tester.tap(find.byIcon(Icons.chat_bubble_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Trips & Chats'), findsOneWidget);
      expect(find.text('No chats or trips yet'), findsOneWidget);
    });
  });
}
