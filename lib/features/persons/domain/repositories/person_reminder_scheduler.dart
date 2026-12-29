import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';

abstract interface class PersonReminderScheduler {
  Future<void> syncPersonReminders(
    List<PersonEntryEntity> openEntriesWithDueDate,
    Map<int, String> personNamesById,
  );
}
