import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/persons/data/models/person.dart';

@Entity(
  tableName: 'installment_plans',
  foreignKeys: [
    ForeignKey(
      childColumns: ['person_id'],
      parentColumns: ['id'],
      entity: Person,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['default_account_id'],
      parentColumns: ['id'],
      entity: Account,
      onDelete: ForeignKeyAction.setNull,
    ),
    ForeignKey(
      childColumns: ['loan_tx_id'],
      parentColumns: ['id'],
      entity: AccountTransaction,
      onDelete: ForeignKeyAction.setNull,
    ),
  ],
)
class InstallmentPlan {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String category;
  @ColumnInfo(name: 'sub_type')
  final String? subType;
  @ColumnInfo(name: 'payment_method')
  final String paymentMethod;
  final String title;
  @ColumnInfo(name: 'provider_name')
  final String providerName;
  @ColumnInfo(name: 'person_id')
  final int? personId;
  @ColumnInfo(name: 'principal_amount')
  final int? principalAmount;
  @ColumnInfo(name: 'down_payment')
  final int? downPayment;
  @ColumnInfo(name: 'upfront_fee')
  final int? upfrontFee;
  @ColumnInfo(name: 'interest_rate')
  final double? interestRate;
  @ColumnInfo(name: 'disbursement_date')
  final int? disbursementDate;
  @ColumnInfo(name: 'default_account_id')
  final int? defaultAccountId;
  @ColumnInfo(name: 'loan_tx_id')
  final int? loanTxId;
  @ColumnInfo(name: 'total_amount')
  final int totalAmount;
  @ColumnInfo(name: 'total_count')
  final int totalCount;
  @ColumnInfo(name: 'guarantee_type')
  final String guaranteeType;
  @ColumnInfo(name: 'guarantor_name')
  final String? guarantorName;
  @ColumnInfo(name: 'reference_code')
  final String? referenceCode;
  @ColumnInfo(name: 'interval_type')
  final String intervalType;
  @ColumnInfo(name: 'penalty_rate')
  final double? penaltyRate;
  @ColumnInfo(name: 'reminder_days_json')
  final String reminderDaysJson;
  @ColumnInfo(name: 'is_completed')
  final bool isCompleted;
  final String status;
  final String? note;
  @ColumnInfo(name: 'created_at')
  final int createdAt;

  const InstallmentPlan({
    this.id,
    required this.category,
    this.subType,
    this.paymentMethod = 'MANUAL',
    required this.title,
    required this.providerName,
    this.personId,
    this.principalAmount,
    this.downPayment,
    this.upfrontFee,
    this.interestRate,
    this.disbursementDate,
    this.defaultAccountId,
    this.loanTxId,
    required this.totalAmount,
    required this.totalCount,
    required this.guaranteeType,
    this.guarantorName,
    this.referenceCode,
    required this.intervalType,
    this.penaltyRate,
    required this.reminderDaysJson,
    this.isCompleted = false,
    this.status = 'ACTIVE',
    this.note,
    required this.createdAt,
  });
}
