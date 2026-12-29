import 'package:flutter/material.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:ui_kit/theme/ui_color.dart';

abstract final class RecurringBillUi {
  static const List<String> jalaliMonthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static String formatPeriodKey(String periodKey) {
    final parts = periodKey.split('-');
    if (parts.length != 2) return periodKey;
    final year = parts[0];
    final monthNum = int.tryParse(parts[1]);
    if (monthNum == null || monthNum < 1 || monthNum > 12) return periodKey;
    return '${jalaliMonthNames[monthNum - 1]} $year';
  }

  static IconData iconFor(RecurringBillKind kind) => switch (kind) {
        RecurringBillKind.housing => Icons.home_work_outlined,
        RecurringBillKind.utility => Icons.bolt_outlined,
        RecurringBillKind.subscription => Icons.wifi_rounded,
        RecurringBillKind.insurance => Icons.shield_outlined,
        RecurringBillKind.educationCommute => Icons.school_outlined,
        RecurringBillKind.other => Icons.receipt_long_outlined,
      };

  static Color bgColor(RecurringBillKind kind) => switch (kind) {
        RecurringBillKind.housing => BgColor.primaryLight,
        RecurringBillKind.utility => BgColor.warningLight,
        RecurringBillKind.subscription => BgColor.accentLight,
        RecurringBillKind.insurance => BgColor.successLight,
        RecurringBillKind.educationCommute => BgColor.infoLight,
        RecurringBillKind.other => BgColor.third,
      };

  static Color iconColor(RecurringBillKind kind) => switch (kind) {
        RecurringBillKind.housing => IconColor.primary,
        RecurringBillKind.utility => IconColor.warning,
        RecurringBillKind.subscription => IconColor.accent,
        RecurringBillKind.insurance => IconColor.success,
        RecurringBillKind.educationCommute => IconColor.info,
        RecurringBillKind.other => IconColor.second,
      };

  static IconData paymentMethodIcon(BillPaymentMethod method) => switch (method) {
        BillPaymentMethod.manual => Icons.credit_card_outlined,
        BillPaymentMethod.autoDebit => Icons.autorenew_rounded,
        BillPaymentMethod.cheque => Icons.receipt_long_outlined,
        BillPaymentMethod.salaryDeduction =>
          Icons.account_balance_wallet_outlined,
        BillPaymentMethod.cash => Icons.payments_outlined,
        BillPaymentMethod.platformWallet =>
          Icons.account_balance_wallet_rounded,
      };

  static Color statusBgColor(BillOccurrenceDisplayStatus status) =>
      switch (status) {
        BillOccurrenceDisplayStatus.paid => BgColor.successLight,
        BillOccurrenceDisplayStatus.skipped => BgColor.third,
        BillOccurrenceDisplayStatus.overdue => BgColor.dangerLight,
        BillOccurrenceDisplayStatus.dueToday => BgColor.warningLight,
        BillOccurrenceDisplayStatus.upcoming => BgColor.primaryLight,
      };

  static Color statusTextColor(BillOccurrenceDisplayStatus status) =>
      switch (status) {
        BillOccurrenceDisplayStatus.paid => ContentColor.success,
        BillOccurrenceDisplayStatus.skipped => ContentColor.second,
        BillOccurrenceDisplayStatus.overdue => ContentColor.danger,
        BillOccurrenceDisplayStatus.dueToday => ContentColor.warning,
        BillOccurrenceDisplayStatus.upcoming => ContentColor.primary,
      };
}
