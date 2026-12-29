import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';

@Entity(
  tableName: 'bill_occurrences',
  foreignKeys: [
    ForeignKey(
      childColumns: ['bill_id'],
      parentColumns: ['id'],
      entity: RecurringBill,
      onDelete: ForeignKeyAction.cascade,
    ),
    ForeignKey(
      childColumns: ['linked_account_tx_id'],
      parentColumns: ['id'],
      entity: AccountTransaction,
      onDelete: ForeignKeyAction.setNull,
    ),
  ],
  indices: [
    Index(value: ['bill_id']),
    Index(value: ['due_date']),
    Index(value: ['bill_id', 'period_key'], unique: true),
  ],
)
class BillOccurrence {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'bill_id')
  final int billId;
  @ColumnInfo(name: 'period_key')
  final String periodKey;
  @ColumnInfo(name: 'due_date')
  final int dueDate;
  @ColumnInfo(name: 'expected_amount')
  final int expectedAmount;
  @ColumnInfo(name: 'paid_amount')
  final int paidAmount;
  final String status;
  @ColumnInfo(name: 'paid_date')
  final int? paidDate;
  @ColumnInfo(name: 'tracking_code')
  final String? trackingCode;
  @ColumnInfo(name: 'receipt_path')
  final String? receiptPath;
  @ColumnInfo(name: 'linked_account_tx_id')
  final int? linkedAccountTxId;
  final String? note;

  const BillOccurrence({
    this.id,
    required this.billId,
    required this.periodKey,
    required this.dueDate,
    required this.expectedAmount,
    this.paidAmount = 0,
    required this.status,
    this.paidDate,
    this.trackingCode,
    this.receiptPath,
    this.linkedAccountTxId,
    this.note,
  });
}
