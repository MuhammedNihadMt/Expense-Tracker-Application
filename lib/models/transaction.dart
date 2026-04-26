import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 1)
class Transaction extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  double amount;

  @HiveField(2)
  DateTime date;

  @HiveField(3)
  String type;

  @HiveField(4)
  String category;

  @HiveField(5)
  String? note;

  @HiveField(6)
  String currency;

  @HiveField(7)
  String? goalId;

  @HiveField(8)
  String goalName;

  Transaction({
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
    this.note = "",
    required this.currency,
    this.goalId,
    this.goalName = "",
  });
}
