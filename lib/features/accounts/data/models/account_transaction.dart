import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/category.dart';

@Entity(
  tableName: 'transactions',
  foreignKeys: [
    ForeignKey(
      childColumns: ['account_id'],
      parentColumns: ['id'],
      entity: Account,
      onDelete: ForeignKeyAction.restrict,
    ),
    ForeignKey(
      childColumns: ['to_account_id'],
      parentColumns: ['id'],
      entity: Account,
      onDelete: ForeignKeyAction.restrict,
    ),
    ForeignKey(
      childColumns: ['category_id'],
      parentColumns: ['id'],
      entity: Category,
      onDelete: ForeignKeyAction.setNull,
    ),
  ],
  indices: [
    Index(value: ['date_epoch']),
  ],
)
class AccountTransaction {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'account_id')
  final int accountId;
  @ColumnInfo(name: 'to_account_id')
  final int? toAccountId;
  @ColumnInfo(name: 'category_id')
  final int? categoryId;
  final String type;
  final int amount;
  @ColumnInfo(name: 'date_epoch')
  final int dateEpoch;
  final String? note;
  @ColumnInfo(name: 'receipt_path')
  final String? receiptPath;

  const AccountTransaction({
    this.id,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    required this.type,
    required this.amount,
    required this.dateEpoch,
    this.note,
    this.receiptPath,
  });
}
