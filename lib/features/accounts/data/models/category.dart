import 'package:floor/floor.dart';

@Entity(tableName: 'categories')
class Category {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String name;
  final String type;
  @ColumnInfo(name: 'icon_name')
  final String iconName;
  @ColumnInfo(name: 'color_hex')
  final String colorHex;
  @ColumnInfo(name: 'monthly_budget')
  final int? monthlyBudget;

  const Category({
    this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorHex,
    this.monthlyBudget,
  });
}
