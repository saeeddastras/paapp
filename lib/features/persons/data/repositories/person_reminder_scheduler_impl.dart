import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_reminder_scheduler.dart';

class PersonReminderSchedulerImpl implements PersonReminderScheduler {
  static const int _personNotificationBaseId = 2100000000;
  static const int _maxPersonNotificationIdExclusive = 2140000000;
  static const List<int> _defaultOffsets = [1, 0];

  final NotificationService _notificationService;

  const PersonReminderSchedulerImpl(this._notificationService);

  @override
  Future<void> syncPersonReminders(
    List<PersonEntryEntity> openEntriesWithDueDate,
    Map<int, String> personNamesById,
  ) async {
    final payloads = <ScheduledReminderPayload>[];

    for (final entry in openEntriesWithDueDate) {
      if (entry.isClosed || entry.dueDate == null || entry.id == null) continue;
      final dueJalali = entry.dueJalali;
      if (dueJalali == null) continue;
      final dueGregorian = dueJalali.toGregorian();
      final personName = personNamesById[entry.personId] ?? 'شخص';

      for (var i = 0; i < _defaultOffsets.length; i++) {
        final offsetDays = _defaultOffsets[i];
        final rawReminderDate = DateTime(
          dueGregorian.year,
          dueGregorian.month,
          dueGregorian.day,
          10,
          30,
        ).subtract(Duration(days: offsetDays));
        final reminderDate = NotificationService.resolveReminderScheduleTime(
          rawReminderDate,
        );
        if (reminderDate == null) continue;

        final notificationId =
            _personNotificationBaseId + (entry.id! * 10) + i;
        final whenLabel = offsetDays == 0
            ? 'امروز موعد وعده تسویه است'
            : 'فردا موعد وعده تسویه است';

        payloads.add(
          ScheduledReminderPayload(
            notificationId: notificationId,
            title: 'وعده با $personName • ${entry.type.label}',
            body:
                '$whenLabel • ${entry.title} به مبلغ ${CurrencyFormatter.format(entry.amount)}',
            scheduledLocalDateTime: reminderDate,
            payload: 'person:${entry.personId}',
          ),
        );
      }
    }

    await _notificationService.syncScopedRollingWindowReminders(
      ownsId: (id) =>
          id >= _personNotificationBaseId &&
          id < _maxPersonNotificationIdExclusive,
      reminders: payloads,
      scope: 'persons',
    );
  }
}
