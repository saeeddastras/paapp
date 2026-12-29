import 'package:floor/floor.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';

@Entity(
  tableName: 'plan_attachments',
  foreignKeys: [
    ForeignKey(
      childColumns: ['plan_id'],
      parentColumns: ['id'],
      entity: InstallmentPlan,
      onDelete: ForeignKeyAction.cascade,
    ),
    ForeignKey(
      childColumns: ['bill_id'],
      parentColumns: ['id'],
      entity: RecurringBill,
      onDelete: ForeignKeyAction.cascade,
    ),
  ],
  indices: [
    Index(value: ['plan_id']),
    Index(value: ['bill_id']),
  ],
)
class PlanAttachment {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'plan_id')
  final int? planId;
  @ColumnInfo(name: 'bill_id')
  final int? billId;
  final String kind;
  final String? title;
  @ColumnInfo(name: 'file_path')
  final String filePath;
  @ColumnInfo(name: 'created_at')
  final int createdAt;

  const PlanAttachment({
    this.id,
    this.planId,
    this.billId,
    required this.kind,
    this.title,
    required this.filePath,
    required this.createdAt,
  });
}
