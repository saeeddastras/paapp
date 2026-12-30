import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_reminder_scheduler.dart';

class ChequeReminderSchedulerImpl implements ChequeReminderScheduler {
  static const int _chequeNotificationBaseId = 2000000000;
  static const int _maxChequeNotificationIdExclusive = 2100000000;
  static const List<int> _defaultOffsets = [3, 1, 0];

  final NotificationService _notificationService;

  const ChequeReminderSchedulerImpl(this._notificationService);

  @override
  Future<void> syncChequeReminders(List<ChequeEntity> cheques) async {
    final payloads = <ScheduledReminderPayload>[];

    for (final ch in cheques) {
      if (!ch.status.isPending || ch.id == null) continue;
      // Avoid duplicate notification if already scheduled under Installments.
      if (ch.installmentId != null) continue;

      final dueGregorian = ch.dueJalali.toGregorian();
      for (var i = 0; i < _defaultOffsets.length; i++) {
        final offsetDays = _defaultOffsets[i];
        final rawReminderDate = DateTime(
          dueGregorian.year,
          dueGregorian.month,
          dueGregorian.day,
          10,
          15,
        ).subtract(Duration(days: offsetDays));
        final reminderDate = NotificationService.resolveReminderScheduleTime(
          rawReminderDate,
        );
        if (reminderDate == null) continue;

        final notificationId =
            _chequeNotificationBaseId + (ch.id! * 10) + i;
        final whenLabel = offsetDays == 0
            ? 'امروز سررسید چک است'
            : '${JalaliDateUtils.toPersianDigits('$offsetDays')} روز تا سررسید چک';
        final sayadStatus = ch.isSayadRegistered ? '' : ' • هشدار: ثبت‌نشده صیاد';

        payloads.add(
          ScheduledReminderPayload(
            notificationId: notificationId,
            title: '${ch.type.label} • ${ch.bankName}',
            body:
                '$whenLabel • مبلغ ${CurrencyFormatter.format(ch.amount)}$sayadStatus',
            scheduledLocalDateTime: reminderDate,
            payload: 'cheque:${ch.id}',
          ),
        );
      }
    }

    await _notificationService.syncScopedRollingWindowReminders(
      ownsId: (id) =>
          id >= _chequeNotificationBaseId &&
          id < _maxChequeNotificationIdExclusive,
      reminders: payloads,
      scope: 'cheques',
    );
  }
}
