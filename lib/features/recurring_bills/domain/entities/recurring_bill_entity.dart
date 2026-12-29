import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class RecurringBillEntity extends Equatable {
  static const int allMonthsMask = 4095; // 12 bits: months 1..12

  final int? id;
  final String title;
  final RecurringBillKind billKind;
  final String? billIdentifier;
  final int? categoryId;
  final int defaultAmount;
  final bool isVariableAmount;
  final BillingCycle billingCycle;
  final int dueDayOfMonth;
  final BillPaymentMethod paymentMethod;
  final int activeMonthsMask;
  final int? personId;
  final int? defaultAccountId;
  final List<int> reminderDays;
  final int? renewalReminderDays;
  final int startDate;
  final int? endDate;
  final bool isActive;
  final String? note;
  final int createdAt;

  const RecurringBillEntity({
    this.id,
    required this.title,
    this.billKind = RecurringBillKind.utility,
    this.billIdentifier,
    this.categoryId,
    required this.defaultAmount,
    this.isVariableAmount = false,
    required this.billingCycle,
    required this.dueDayOfMonth,
    this.paymentMethod = BillPaymentMethod.manual,
    this.activeMonthsMask = allMonthsMask,
    this.personId,
    this.defaultAccountId,
    this.reminderDays = const [2, 0],
    this.renewalReminderDays,
    required this.startDate,
    this.endDate,
    this.isActive = true,
    this.note,
    required this.createdAt,
  });

  Jalali get startJalali => JalaliDateUtils.jalaliFromEpoch(startDate);

  Jalali? get endJalali =>
      endDate == null ? null : JalaliDateUtils.jalaliFromEpoch(endDate!);

  bool isMonthActive(int jalaliMonth) {
    if (jalaliMonth < 1 || jalaliMonth > 12) return false;
    return (activeMonthsMask & (1 << (jalaliMonth - 1))) != 0;
  }

  List<int> get activeMonthsList {
    final months = <int>[];
    for (var m = 1; m <= 12; m++) {
      if (isMonthActive(m)) months.add(m);
    }
    return months;
  }

  bool get hasCustomActiveMonths => activeMonthsMask != allMonthsMask;

  static int buildMonthsMask(Iterable<int> months) {
    var mask = 0;
    for (final m in months) {
      if (m >= 1 && m <= 12) {
        mask |= 1 << (m - 1);
      }
    }
    return mask == 0 ? allMonthsMask : mask;
  }

  bool isExpiredAt(Jalali today) {
    final end = endJalali;
    if (end == null) return false;
    return JalaliDateUtils.compareJalaliDay(today, end) > 0;
  }

  int? daysUntilEndAt(Jalali today) {
    final end = endJalali;
    if (end == null) return null;
    return JalaliDateUtils.daysBetweenJalali(today, end);
  }

  bool isRenewalDueAt(Jalali today) {
    final remainingDays = daysUntilEndAt(today);
    final threshold = renewalReminderDays;
    if (remainingDays == null || threshold == null || threshold < 0) {
      return false;
    }
    return remainingDays >= 0 && remainingDays <= threshold;
  }

  @override
  List<Object?> get props => [
        id,
        title,
        billKind,
        billIdentifier,
        categoryId,
        defaultAmount,
        isVariableAmount,
        billingCycle,
        dueDayOfMonth,
        paymentMethod,
        activeMonthsMask,
        personId,
        defaultAccountId,
        reminderDays,
        renewalReminderDays,
        startDate,
        endDate,
        isActive,
        note,
        createdAt,
      ];
}
