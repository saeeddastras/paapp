import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';

class SyncInstallmentRemindersUseCase {
  final InstallmentRepository _repository;
  final ReminderScheduler _scheduler;

  const SyncInstallmentRemindersUseCase(this._repository, this._scheduler);

  Future<void> call() async {
    final result = await _repository.getAllPlanSummaries();
    if (result case Success(:final data)) {
      await _scheduler.syncInstallmentReminders(data);
    }
  }
}
