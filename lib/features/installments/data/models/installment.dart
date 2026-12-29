import 'package:floor/floor.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';

@Entity(
  tableName: 'installments',
  foreignKeys: [
    ForeignKey(
      childColumns: ['plan_id'],
      parentColumns: ['id'],
      entity: InstallmentPlan,
      onDelete: ForeignKeyAction.cascade,
    ),
  ],
  indices: [
    Index(value: ['plan_id']),
    Index(value: ['due_date']),
  ],
)
class Installment {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'plan_id')
  final int planId;
  @ColumnInfo(name: 'installment_number')
  final int installmentNumber;
  final int amount;
  @ColumnInfo(name: 'paid_amount')
  final int paidAmount;
  @ColumnInfo(name: 'waived_amount')
  final int waivedAmount;
  @ColumnInfo(name: 'due_date')
  final int dueDate;
  @ColumnInfo(name: 'cheque_sayadi_id')
  final String? chequeSayadiId;
  final String? note;

  const Installment({
    this.id,
    required this.planId,
    required this.installmentNumber,
    required this.amount,
    this.paidAmount = 0,
    this.waivedAmount = 0,
    required this.dueDate,
    this.chequeSayadiId,
    this.note,
  });
}
