import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/settlement_checkpoint.dart';

@Entity(
  tableName: 'person_entries',
  foreignKeys: [
    ForeignKey(
      childColumns: ['person_id'],
      parentColumns: ['id'],
      entity: Person,
      onDelete: ForeignKeyAction.cascade,
    ),
    ForeignKey(
      childColumns: ['linked_account_tx_id'],
      parentColumns: ['id'],
      entity: AccountTransaction,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['settlement_id'],
      parentColumns: ['id'],
      entity: SettlementCheckpoint,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['target_entry_id'],
      parentColumns: ['id'],
      entity: PersonEntry,
      onDelete: ForeignKeyAction.setNull,
    ),
  ],
  indices: [
    Index(value: ['person_id']),
    Index(value: ['entry_date']),
    Index(value: ['target_entry_id']),
  ],
)
class PersonEntry {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'person_id')
  final int personId;
  final String type;
  final int amount;
  final String title;
  final String? note;
  @ColumnInfo(name: 'entry_date')
  final int entryDate;
  @ColumnInfo(name: 'due_date')
  final int? dueDate;
  @ColumnInfo(name: 'tracking_code')
  final String? trackingCode;
  @ColumnInfo(name: 'receipt_path')
  final String? receiptPath;
  @ColumnInfo(name: 'linked_account_tx_id')
  final int? linkedAccountTxId;
  @ColumnInfo(name: 'settlement_id')
  final int? settlementId;
  @ColumnInfo(name: 'target_entry_id')
  final int? targetEntryId;

  const PersonEntry({
    this.id,
    required this.personId,
    required this.type,
    required this.amount,
    required this.title,
    this.note,
    required this.entryDate,
    this.dueDate,
    this.trackingCode,
    this.receiptPath,
    this.linkedAccountTxId,
    this.settlementId,
    this.targetEntryId,
  });
}
