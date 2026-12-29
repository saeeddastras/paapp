import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';

abstract interface class BillReminderScheduler {
  Future<void> syncBillReminders(List<RecurringBillSummaryEntity> bills);
}
