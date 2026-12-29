import 'package:floor/floor.dart';

@Entity(tableName: 'persons')
class Person {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String name;
  final String? phone;
  @ColumnInfo(name: 'card_number')
  final String? cardNumber;
  final String? iban;
  @ColumnInfo(name: 'group_tag')
  final String groupTag;
  @ColumnInfo(name: 'include_in_net_worth')
  final bool includeInNetWorth;
  @ColumnInfo(name: 'created_at')
  final int createdAt;

  const Person({
    this.id,
    required this.name,
    this.phone,
    this.cardNumber,
    this.iban,
    this.groupTag = 'OTHER',
    this.includeInNetWorth = true,
    required this.createdAt,
  });
}
