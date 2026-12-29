import 'package:equatable/equatable.dart';

class ExpenseCategoryEntity extends Equatable {
  final int? id;
  final String name;
  final String type;
  final String iconName;
  final String colorHex;
  final int? monthlyBudget;

  const ExpenseCategoryEntity({
    this.id,
    required this.name,
    this.type = 'EXPENSE',
    required this.iconName,
    required this.colorHex,
    this.monthlyBudget,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        iconName,
        colorHex,
        monthlyBudget,
      ];
}
