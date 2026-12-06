import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'transaction_category.dart';

/// Immutable domain and Hive persistence model representing a financial transaction.
@immutable
@HiveType(typeId: 0)
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    this.note,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final double amount;

  @HiveField(2)
  final TransactionCategory category;

  @HiveField(3)
  final TransactionType type;

  @HiveField(4)
  final DateTime date;

  @HiveField(5)
  final String? note;

  bool get isExpense => type == TransactionType.expense;
  bool get isIncome => type == TransactionType.income;

  TransactionModel copyWith({
    String? id,
    double? amount,
    TransactionCategory? category,
    TransactionType? type,
    DateTime? date,
    String? note,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      type: type ?? this.type,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionModel &&
        other.id == id &&
        other.amount == amount &&
        other.category == category &&
        other.type == type &&
        other.date == date &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(
        id,
        amount,
        category,
        type,
        date,
        note,
      );
}

/// Binary Hive adapter for [TransactionModel] (typeId: 0).
class TransactionModelAdapter extends TypeAdapter<TransactionModel> {
  @override
  final int typeId = 0;

  @override
  TransactionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TransactionModel(
      id: fields[0] as String,
      amount: (fields[1] as num).toDouble(),
      category: fields[2] as TransactionCategory,
      type: fields[3] as TransactionType,
      date: fields[4] as DateTime,
      note: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, TransactionModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.amount)
      ..writeByte(2)
      ..write(obj.category)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.date)
      ..writeByte(5)
      ..write(obj.note);
  }
}

/// Binary Hive adapter for [TransactionCategory] (typeId: 1).
class TransactionCategoryAdapter extends TypeAdapter<TransactionCategory> {
  @override
  final int typeId = 1;

  @override
  TransactionCategory read(BinaryReader reader) {
    final index = reader.readByte();
    if (index >= 0 && index < TransactionCategory.values.length) {
      return TransactionCategory.values[index];
    }
    return TransactionCategory.other;
  }

  @override
  void write(BinaryWriter writer, TransactionCategory obj) {
    writer.writeByte(obj.index);
  }
}

/// Binary Hive adapter for [TransactionType] (typeId: 2).
class TransactionTypeAdapter extends TypeAdapter<TransactionType> {
  @override
  final int typeId = 2;

  @override
  TransactionType read(BinaryReader reader) {
    final index = reader.readByte();
    if (index >= 0 && index < TransactionType.values.length) {
      return TransactionType.values[index];
    }
    return TransactionType.expense;
  }

  @override
  void write(BinaryWriter writer, TransactionType obj) {
    writer.writeByte(obj.index);
  }
}
