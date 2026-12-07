import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/models/group_expense_model.dart';
import '../../../../core/services/hive_storage_service.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';

/// Manages the reactive list of expense-splitting groups backed by Hive.
class GroupListNotifier extends Notifier<List<ExpenseGroupModel>> {
  static const Uuid _uuid = Uuid();

  HiveStorageService get _storage => ref.read(hiveStorageServiceProvider);

  @override
  List<ExpenseGroupModel> build() {
    return _storage.getAllGroups();
  }

  /// Creates a new expense group, trip, celebration, or function.
  Future<void> createGroup({
    required String name,
    required List<String> members,
    EventCategory eventCategory = EventCategory.general,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
  }) async {
    final cleanName = name.trim();
    final cleanMembers = <String>[];
    for (final member in members) {
      final trimmed = member.trim();
      if (trimmed.isNotEmpty && !cleanMembers.contains(trimmed)) {
        cleanMembers.add(trimmed);
      }
    }

    if (cleanName.isEmpty || cleanMembers.length < 2) return;

    final trimmedDestination = destination?.trim();
    final group = ExpenseGroupModel(
      id: _uuid.v4(),
      name: cleanName,
      members: cleanMembers,
      expenses: const [],
      createdAt: DateTime.now(),
      eventCategory: eventCategory,
      destination:
          (trimmedDestination == null || trimmedDestination.isEmpty)
              ? null
              : trimmedDestination,
      startDate: startDate,
      endDate: endDate,
      budget: budget,
    );

    await _storage.saveGroup(group);
    state = [group, ...state];
  }

  /// Deletes an entire group by [groupId].
  Future<void> deleteGroup(String groupId) async {
    await _storage.deleteGroup(groupId);
    state = state.where((g) => g.id != groupId).toList(growable: false);
  }

  /// Adds a shared expense entry to the specified group.
  Future<void> addGroupExpense({
    required String groupId,
    required String title,
    required double amount,
    required String paidBy,
    required List<String> splitAmong,
    required DateTime date,
  }) async {
    final index = state.indexWhere((g) => g.id == groupId);
    if (index == -1) return;

    final current = state[index];
    final item = GroupExpenseItem(
      id: _uuid.v4(),
      title: title.trim(),
      amount: amount,
      paidBy: paidBy,
      splitAmong: splitAmong.isEmpty ? current.members : splitAmong,
      date: date,
    );

    final updatedExpenses = [item, ...current.expenses]
      ..sort((a, b) => b.date.compareTo(a.date));
    final updatedGroup = current.copyWith(expenses: updatedExpenses);

    await _storage.saveGroup(updatedGroup);
    final nextState = [...state];
    nextState[index] = updatedGroup;
    state = nextState;
  }

  /// Removes a shared expense entry from the specified group.
  Future<void> deleteGroupExpense({
    required String groupId,
    required String expenseId,
  }) async {
    final index = state.indexWhere((g) => g.id == groupId);
    if (index == -1) return;

    final current = state[index];
    final updatedExpenses = current.expenses
        .where((e) => e.id != expenseId)
        .toList(growable: false);
    final updatedGroup = current.copyWith(expenses: updatedExpenses);

    await _storage.saveGroup(updatedGroup);
    final nextState = [...state];
    nextState[index] = updatedGroup;
    state = nextState;
  }
}

final groupListProvider =
    NotifierProvider<GroupListNotifier, List<ExpenseGroupModel>>(
  GroupListNotifier.new,
);
