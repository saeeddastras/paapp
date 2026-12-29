import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/persons/data/models/person.dart';

@Entity(
  tableName: 'recurring_bills',
  foreignKeys: [
    ForeignKey(
      childColumns: ['category_id'],
      parentColumns: ['id'],
      entity: Category,
      onDelete: ForeignKeyAction.setNull,
    ),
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
  ],
)
class RecurringBill {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String title;
  @ColumnInfo(name: 'bill_kind')
  final String billKind;
  @ColumnInfo(name: 'bill_identifier')
  final String? billIdentifier;
  @ColumnInfo(name: 'category_id')
  final int? categoryId;
  @ColumnInfo(name: 'default_amount')
  final int defaultAmount;
  @ColumnInfo(name: 'is_variable_amount')
  final bool isVariableAmount;
  @ColumnInfo(name: 'billing_cycle')
  final String billingCycle;
  @ColumnInfo(name: 'due_day_of_month')
  final int dueDayOfMonth;
  @ColumnInfo(name: 'payment_method')
  final String paymentMethod;
  @ColumnInfo(name: 'active_months_mask')
  final int activeMonthsMask;
  @ColumnInfo(name: 'person_id')
  final int? personId;
  @ColumnInfo(name: 'default_account_id')
  final int? defaultAccountId;
  @ColumnInfo(name: 'reminder_days_json')
  final String reminderDaysJson;
  @ColumnInfo(name: 'renewal_reminder_days')
  final int? renewalReminderDays;
  @ColumnInfo(name: 'start_date')
  final int startDate;
  @ColumnInfo(name: 'end_date')
  final int? endDate;
  @ColumnInfo(name: 'is_active')
  final bool isActive;
  final String? note;
  @ColumnInfo(name: 'created_at')
  final int createdAt;

  const RecurringBill({
    this.id,
    required this.title,
    this.billKind = 'UTILITY',
    this.billIdentifier,
    this.categoryId,
    required this.defaultAmount,
    this.isVariableAmount = false,
    required this.billingCycle,
    required this.dueDayOfMonth,
    this.paymentMethod = 'MANUAL',
    this.activeMonthsMask = 4095,
    this.personId,
    this.defaultAccountId,
    required this.reminderDaysJson,
    this.renewalReminderDays,
    required this.startDate,
    this.endDate,
    this.isActive = true,
    this.note,
    required this.createdAt,
  });
}
