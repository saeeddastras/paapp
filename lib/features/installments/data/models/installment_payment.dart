import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/installments/data/models/installment.dart';

@Entity(
  tableName: 'installment_payments',
  foreignKeys: [
    ForeignKey(
      childColumns: ['installment_id'],
      parentColumns: ['id'],
      entity: Installment,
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
    Index(value: ['installment_id']),
  ],
)
class InstallmentPayment {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'installment_id')
  final int installmentId;
  final int amount;
  @ColumnInfo(name: 'paid_date')
  final int paidDate;
  @ColumnInfo(name: 'is_early_settlement')
  final bool isEarlySettlement;
  @ColumnInfo(name: 'tracking_code')
  final String? trackingCode;
  @ColumnInfo(name: 'receipt_path')
  final String? receiptPath;
  @ColumnInfo(name: 'linked_account_tx_id')
  final int? linkedAccountTxId;
  final String? note;
  @ColumnInfo(name: 'created_at')
  final int createdAt;

  const InstallmentPayment({
    this.id,
    required this.installmentId,
    required this.amount,
    required this.paidDate,
    this.isEarlySettlement = false,
    this.trackingCode,
    this.receiptPath,
    this.linkedAccountTxId,
    this.note,
    required this.createdAt,
  });
}
