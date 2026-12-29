import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';

@Entity(
  tableName: 'cheques',
  foreignKeys: [
    ForeignKey(
      childColumns: ['person_id'],
      parentColumns: ['id'],
      entity: Person,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['installment_id'],
      parentColumns: ['id'],
      entity: Installment,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['bill_occurrence_id'],
      parentColumns: ['id'],
      entity: BillOccurrence,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['account_id'],
      parentColumns: ['id'],
      entity: Account,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['linked_account_tx_id'],
      parentColumns: ['id'],
      entity: AccountTransaction,
      onDelete: ForeignKeyAction.setNull,
    ),
  ],
  indices: [
    Index(value: ['due_date']),
    Index(value: ['installment_id']),
    Index(value: ['bill_occurrence_id']),
    Index(value: ['account_id']),
  ],
)
class Cheque {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String type;
  @ColumnInfo(name: 'sayadi_id')
  final String? sayadiId;
  final int amount;
  @ColumnInfo(name: 'due_date')
  final int dueDate;
  @ColumnInfo(name: 'bank_name')
  final String bankName;
  @ColumnInfo(name: 'account_id')
  final int? accountId;
  @ColumnInfo(name: 'person_id')
  final int? personId;
  @ColumnInfo(name: 'installment_id')
  final int? installmentId;
  @ColumnInfo(name: 'bill_occurrence_id')
  final int? billOccurrenceId;
  final String status;
  @ColumnInfo(name: 'is_sayad_registered')
  final bool isSayadRegistered;
  @ColumnInfo(name: 'linked_account_tx_id')
  final int? linkedAccountTxId;
  @ColumnInfo(name: 'receipt_path')
  final String? receiptPath;
  final String? note;

  const Cheque({
    this.id,
    required this.type,
    this.sayadiId,
    required this.amount,
    required this.dueDate,
    required this.bankName,
    this.accountId,
    this.personId,
    this.installmentId,
    this.billOccurrenceId,
    required this.status,
    this.isSayadRegistered = true,
    this.linkedAccountTxId,
    this.receiptPath,
    this.note,
  });
}
