import 'package:floor/floor.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';

@Entity(
  tableName: 'plan_guarantees',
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
  ],
)
class PlanGuarantee {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  @ColumnInfo(name: 'plan_id')
  final int planId;
  @ColumnInfo(name: 'guarantee_type')
  final String guaranteeType;
  final String? name;
  final String? phone;
  final int? amount;
  @ColumnInfo(name: 'sayadi_id')
  final String? sayadiId;
  final String? note;

  const PlanGuarantee({
    this.id,
    required this.planId,
    required this.guaranteeType,
    this.name,
    this.phone,
    this.amount,
    this.sayadiId,
    this.note,
  });
}
