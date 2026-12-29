import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_reminder_scheduler.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class SyncPersonRemindersUseCase {
  final PersonRepository _repository;
  final PersonReminderScheduler _scheduler;

  const SyncPersonRemindersUseCase(this._repository, this._scheduler);

  Future<Result<void>> call() async {
    final personsRes = await _repository.getAllPersons();
    final entriesRes = await _repository.getOpenEntriesWithDueDate();

    switch (entriesRes) {
      case Err(:final failure):
        return Err(failure);
      case Success<List<PersonEntryEntity>>(:final data):
        final personNames = <int, String>{};
        if (personsRes case Success<List<PersonEntity>>(data: final persons)) {
          for (final p in persons) {
            if (p.id != null) {
              personNames[p.id!] = p.name;
            }
          }
        }
        await _scheduler.syncPersonReminders(data, personNames);
        return const Success(null);
    }
  }
}
