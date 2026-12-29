import 'package:floor/floor.dart';
import 'package:paapp/features/persons/data/models/person.dart';

@Entity(
  tableName: 'settlement_checkpoints',
  foreignKeys: [
    ForeignKey(
      childColumns: ['person_id'],
      parentColumns: ['id'],
      entity: Person,
      onDelete: ForeignKeyAction.cascade,
    ),
  ],
  indices: [
    Index(value: ['person_id']),
  ],
)
class SettlementCheckpoint {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'person_id')
  final int personId;
  @ColumnInfo(name: 'settled_at')
  final int settledAt;
  final String? note;

  const SettlementCheckpoint({
    this.id,
    required this.personId,
    required this.settledAt,
    this.note,
  });
}
