import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/bill_reminder_scheduler.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class SyncBillRemindersUseCase {
  final RecurringBillRepository _repository;
  final BillReminderScheduler _scheduler;

  const SyncBillRemindersUseCase(this._repository, this._scheduler);

  Future<void> call() async {
    final res = await _repository.getAllBillSummaries();
    if (res is Success<List<RecurringBillSummaryEntity>>) {
      await _scheduler.syncBillReminders(res.data);
    }
  }
}
