import 'package:floor/floor.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';

@Entity(
  tableName: 'person_entry_items',
  foreignKeys: [
    ForeignKey(
      childColumns: ['entry_id'],
      parentColumns: ['id'],
      entity: PersonEntry,
      onDelete: ForeignKeyAction.cascade,
    ),
  ],
  indices: [
    Index(value: ['entry_id']),
  ],
)
class PersonEntryItem {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'entry_id')
  final int entryId;
  @ColumnInfo(name: 'item_title')
  final String itemTitle;
  @ColumnInfo(name: 'item_amount')
  final int itemAmount;

  const PersonEntryItem({
    this.id,
    required this.entryId,
    required this.itemTitle,
    required this.itemAmount,
  });
}
