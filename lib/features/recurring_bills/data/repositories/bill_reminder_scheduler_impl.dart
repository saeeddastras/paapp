import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/bill_reminder_scheduler.dart';

class BillReminderSchedulerImpl implements BillReminderScheduler {
  static const int _occurrenceNotificationBaseId = 1000000000;
  static const int _renewalNotificationBaseId = 1500000000;
  static const int _maxBillNotificationIdExclusive = 2000000000;

  final NotificationService _notificationService;

  const BillReminderSchedulerImpl(this._notificationService);

  @override
  Future<void> syncBillReminders(List<RecurringBillSummaryEntity> bills) async {
    final payloads = <ScheduledReminderPayload>[];

    for (final summary in bills) {
      final bill = summary.bill;
      if (!bill.isActive) continue;

      for (final occ in summary.occurrences) {
        if (!occ.isPending || occ.id == null) continue;
        final dueGregorian = occ.dueJalali.toGregorian();
        final estimatedAmount = summary.effectiveAmountFor(occ);

        for (final offsetDays in bill.reminderDays) {
          if (offsetDays < 0) continue;
          final rawReminderDate = DateTime(
            dueGregorian.year,
            dueGregorian.month,
            dueGregorian.day,
            9,
            30,
          ).subtract(Duration(days: offsetDays));
          final reminderDate = NotificationService.resolveReminderScheduleTime(
            rawReminderDate,
          );
          if (reminderDate == null) continue;

          final notificationId =
              _occurrenceNotificationBaseId + (occ.id! * 100) + (offsetDays % 100);
          final whenLabel = offsetDays == 0
              ? 'امروز سررسید پرداخت است'
              : '${JalaliDateUtils.toPersianDigits(offsetDays.toString())} روز تا سررسید';

          final methodHint = switch (bill.paymentMethod) {
            BillPaymentMethod.autoDebit =>
              ' • برداشت خودکار (موجودی حساب را بررسی کنید)',
            BillPaymentMethod.cheque =>
              ' • چک صیادی (موجودی حساب جاری را بررسی کنید)',
            BillPaymentMethod.salaryDeduction => ' • کسر از حقوق',
            _ => '',
          };

          final amountHint = bill.isVariableAmount
              ? (estimatedAmount > 0
                  ? 'برآورد ${CurrencyFormatter.format(estimatedAmount)} (زمان استعلام مبلغ)'
                  : 'زمان استعلام و ثبت مبلغ فیش')
              : 'مبلغ ${CurrencyFormatter.format(estimatedAmount)}';

          payloads.add(
            ScheduledReminderPayload(
              notificationId: notificationId,
              title: '${bill.title} (${bill.billKind.label})',
              body: '$whenLabel • $amountHint$methodHint',
              scheduledLocalDateTime: reminderDate,
              payload: 'recurring_bill:${bill.id}',
            ),
          );
        }
      }

      if (bill.id != null &&
          bill.endDate != null &&
          bill.renewalReminderDays != null &&
          bill.renewalReminderDays! >= 0) {
        final endGregorian = bill.endJalali!.toGregorian();
        final rawRenewalDate = DateTime(
          endGregorian.year,
          endGregorian.month,
          endGregorian.day,
          10,
          0,
        ).subtract(Duration(days: bill.renewalReminderDays!));
        final renewalDate = NotificationService.resolveReminderScheduleTime(
          rawRenewalDate,
        );
        if (renewalDate != null) {
          final daysFa = JalaliDateUtils.toPersianDigits(
            bill.renewalReminderDays!.toString(),
          );
          payloads.add(
            ScheduledReminderPayload(
              notificationId: _renewalNotificationBaseId + bill.id!,
              title: 'یادآور تمدید: ${bill.title}',
              body: bill.renewalReminderDays == 0
                  ? 'امروز تاریخ پایان قرارداد ${bill.title} است.'
                  : '$daysFa روز تا پایان قرارداد ${bill.title} (${JalaliDateUtils.formatEpoch(bill.endDate!)})',
              scheduledLocalDateTime: renewalDate,
              payload: 'recurring_bill_renew:${bill.id}',
            ),
          );
        }
      }
    }

    await _notificationService.syncScopedRollingWindowReminders(
      ownsId: (id) =>
          id >= _occurrenceNotificationBaseId &&
          id < _maxBillNotificationIdExclusive,
      reminders: payloads,
      scope: 'bills',
    );
  }
}
