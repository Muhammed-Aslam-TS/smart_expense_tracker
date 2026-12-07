import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

/// Category tag for shared group expenses (Trips, Celebrations, Functions, or General).
enum EventCategory {
  general,
  tripTravel,
  celebration,
  functionEvent;

  String get label {
    switch (this) {
      case EventCategory.general:
        return 'General';
      case EventCategory.tripTravel:
        return 'Trip & Travel';
      case EventCategory.celebration:
        return 'Celebration';
      case EventCategory.functionEvent:
        return 'Function';
    }
  }

  IconData get icon {
    switch (this) {
      case EventCategory.general:
        return Icons.group_rounded;
      case EventCategory.tripTravel:
        return Icons.flight_takeoff_rounded;
      case EventCategory.celebration:
        return Icons.celebration_rounded;
      case EventCategory.functionEvent:
        return Icons.event_rounded;
    }
  }
}

/// Represents a simplified debt settlement transfer between two group members.
@immutable
class SettlementTransfer {
  const SettlementTransfer({
    required this.fromMember,
    required this.toMember,
    required this.amount,
  });

  final String fromMember;
  final String toMember;
  final double amount;
}

/// Single shared expense entry inside an [ExpenseGroupModel].
@immutable
@HiveType(typeId: 4)
class GroupExpenseItem {
  const GroupExpenseItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.splitAmong,
    required this.date,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final String paidBy;

  @HiveField(4)
  final List<String> splitAmong;

  @HiveField(5)
  final DateTime date;
}

/// Offline Hive model for an expense-splitting group, trip, celebration, or function.
@immutable
@HiveType(typeId: 3)
class ExpenseGroupModel {
  const ExpenseGroupModel({
    required this.id,
    required this.name,
    required this.members,
    required this.expenses,
    required this.createdAt,
    this.eventCategory = EventCategory.general,
    this.destination,
    this.startDate,
    this.endDate,
    this.budget,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final List<String> members;

  @HiveField(3)
  final List<GroupExpenseItem> expenses;

  @HiveField(4)
  final DateTime createdAt;

  @HiveField(5)
  final EventCategory eventCategory;

  @HiveField(6)
  final String? destination;

  @HiveField(7)
  final DateTime? startDate;

  @HiveField(8)
  final DateTime? endDate;

  @HiveField(9)
  final double? budget;

  double get totalSpend =>
      expenses.fold<double>(0, (sum, item) => sum + item.amount);

  /// Net balance per member (`> 0` means owed money, `< 0` means owes money).
  Map<String, double> get memberBalances {
    final balances = <String, double>{
      for (final member in members) member: 0.0,
    };

    for (final expense in expenses) {
      balances[expense.paidBy] =
          (balances[expense.paidBy] ?? 0.0) + expense.amount;

      final participants =
          expense.splitAmong.isEmpty ? members : expense.splitAmong;
      if (participants.isEmpty) continue;

      final share = expense.amount / participants.length;
      for (final participant in participants) {
        balances[participant] = (balances[participant] ?? 0.0) - share;
      }
    }

    return balances;
  }

  /// Computes minimal transfers required to settle all group balances.
  List<SettlementTransfer> get settlements {
    final balances = memberBalances;
    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    for (final entry in balances.entries) {
      if (entry.value < -0.01) {
        debtors.add(MapEntry(entry.key, -entry.value));
      } else if (entry.value > 0.01) {
        creditors.add(MapEntry(entry.key, entry.value));
      }
    }

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final transfers = <SettlementTransfer>[];
    int i = 0;
    int j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final settledAmount =
          debtor.value < creditor.value ? debtor.value : creditor.value;

      if (settledAmount > 0.01) {
        transfers.add(
          SettlementTransfer(
            fromMember: debtor.key,
            toMember: creditor.key,
            amount: settledAmount,
          ),
        );
      }

      final remainingDebt = debtor.value - settledAmount;
      final remainingCredit = creditor.value - settledAmount;

      if (remainingDebt <= 0.01) {
        i++;
      } else {
        debtors[i] = MapEntry(debtor.key, remainingDebt);
      }

      if (remainingCredit <= 0.01) {
        j++;
      } else {
        creditors[j] = MapEntry(creditor.key, remainingCredit);
      }
    }

    return transfers;
  }

  ExpenseGroupModel copyWith({
    String? id,
    String? name,
    List<String>? members,
    List<GroupExpenseItem>? expenses,
    DateTime? createdAt,
    EventCategory? eventCategory,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
  }) {
    return ExpenseGroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      members: members ?? this.members,
      expenses: expenses ?? this.expenses,
      createdAt: createdAt ?? this.createdAt,
      eventCategory: eventCategory ?? this.eventCategory,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      budget: budget ?? this.budget,
    );
  }
}

/// Binary Hive adapter for [ExpenseGroupModel] (typeId: 3).
class ExpenseGroupModelAdapter extends TypeAdapter<ExpenseGroupModel> {
  @override
  final int typeId = 3;

  @override
  ExpenseGroupModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final catIndex = (fields[5] as int?) ?? 0;
    final category = (catIndex >= 0 && catIndex < EventCategory.values.length)
        ? EventCategory.values[catIndex]
        : EventCategory.general;

    return ExpenseGroupModel(
      id: fields[0] as String,
      name: fields[1] as String,
      members: (fields[2] as List).cast<String>(),
      expenses: (fields[3] as List).cast<GroupExpenseItem>(),
      createdAt: fields[4] as DateTime,
      eventCategory: category,
      destination: fields[6] as String?,
      startDate: fields[7] as DateTime?,
      endDate: fields[8] as DateTime?,
      budget: (fields[9] as num?)?.toDouble(),
    );
  }

  @override
  void write(BinaryWriter writer, ExpenseGroupModel obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.members)
      ..writeByte(3)
      ..write(obj.expenses)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.eventCategory.index)
      ..writeByte(6)
      ..write(obj.destination)
      ..writeByte(7)
      ..write(obj.startDate)
      ..writeByte(8)
      ..write(obj.endDate)
      ..writeByte(9)
      ..write(obj.budget);
  }
}

/// Binary Hive adapter for [GroupExpenseItem] (typeId: 4).
class GroupExpenseItemAdapter extends TypeAdapter<GroupExpenseItem> {
  @override
  final int typeId = 4;

  @override
  GroupExpenseItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return GroupExpenseItem(
      id: fields[0] as String,
      title: fields[1] as String,
      amount: (fields[2] as num).toDouble(),
      paidBy: fields[3] as String,
      splitAmong: (fields[4] as List).cast<String>(),
      date: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, GroupExpenseItem obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.paidBy)
      ..writeByte(4)
      ..write(obj.splitAmong)
      ..writeByte(5)
      ..write(obj.date);
  }
}
