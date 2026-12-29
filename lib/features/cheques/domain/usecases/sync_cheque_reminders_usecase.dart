import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_reminder_scheduler.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class SyncChequeRemindersUseCase {
  final ChequeRepository _repository;
  final ChequeReminderScheduler _scheduler;

  const SyncChequeRemindersUseCase(this._repository, this._scheduler);

  Future<Result<void>> call() async {
    final result = await _repository.getAllCheques();
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        await _scheduler.syncChequeReminders(data);
        return const Success(null);
    }
  }
}
