import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';

class ReminderSchedulerImpl implements ReminderScheduler {
  final NotificationService _notificationService;

  const ReminderSchedulerImpl(this._notificationService);

  @override
  Future<void> syncInstallmentReminders(
    List<InstallmentPlanSummaryEntity> plans,
  ) async {
    final payloads = <ScheduledReminderPayload>[];

    for (final summary in plans) {
      final plan = summary.plan;
      if (plan.isCompleted || plan.isCancelled) continue;

      for (final inst in summary.installments) {
        if (inst.isSettled || inst.id == null) continue;
        final dueJalali = inst.dueJalali;
        final dueGregorian = dueJalali.toGregorian();

        for (final offsetDays in plan.reminderDays) {
          if (offsetDays < 0) continue;
          final rawReminderDate = DateTime(
            dueGregorian.year,
            dueGregorian.month,
            dueGregorian.day,
            9,
            0,
          ).subtract(Duration(days: offsetDays));
          final reminderDate = NotificationService.resolveReminderScheduleTime(
            rawReminderDate,
          );
          if (reminderDate == null) continue;

          // Unique deterministic notification ID per installment + offset.
          final notificationId = (inst.id! * 100) + (offsetDays % 100);
          final whenLabel = offsetDays == 0
              ? 'امروز سررسید قسط است'
              : '${JalaliDateUtils.toPersianDigits(offsetDays.toString())} روز تا سررسید قسط';

          final methodHint = switch (plan.paymentMethod) {
            InstallmentPaymentMethod.autoDebit =>
              ' • برداشت خودکار (موجودی حساب را بررسی کنید)',
            InstallmentPaymentMethod.cheque => () {
                final sayadi = inst.chequeSayadiId?.trim() ?? '';
                final suffix = sayadi.length >= 4
                    ? ' (${JalaliDateUtils.toPersianDigits(sayadi.substring(sayadi.length - 4))}****)'
                    : '';
                return ' • چک صیادی$suffix (موجودی حساب جاری را بررسی کنید)';
              }(),
            InstallmentPaymentMethod.salaryDeduction => ' • کسر از حقوق',
            _ => '',
          };

          payloads.add(
            ScheduledReminderPayload(
              notificationId: notificationId,
              title: '${plan.title} (${plan.providerName})',
              body:
                  '$whenLabel • قسط ${JalaliDateUtils.toPersianDigits(inst.installmentNumber.toString())} به مبلغ ${CurrencyFormatter.format(inst.remainingAmount)}$methodHint',
              scheduledLocalDateTime: reminderDate,
              payload: 'installment_plan:${plan.id}',
            ),
          );
        }
      }
    }

    await _notificationService.syncScopedRollingWindowReminders(
      ownsId: (id) => id >= 0 && id < 1000000000,
      reminders: payloads,
      scope: 'installments',
    );
  }
}
