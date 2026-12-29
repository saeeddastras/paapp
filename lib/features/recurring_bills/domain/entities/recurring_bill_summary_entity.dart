import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class RecurringBillSummaryEntity extends Equatable {
  final RecurringBillEntity bill;
  final List<BillOccurrenceEntity> occurrences;

  const RecurringBillSummaryEntity({
    required this.bill,
    required this.occurrences,
  });

  int get paidCount => occurrences.where((o) => o.isPaid).length;

  int get pendingCount => occurrences.where((o) => o.isPending).length;

  int get skippedCount => occurrences.where((o) => o.isSkipped).length;

  int get totalPaidAmount => occurrences
      .where((o) => o.isPaid)
      .fold<int>(0, (sum, o) => sum + o.paidAmount);

  List<BillOccurrenceEntity> overdueOccurrencesAt(Jalali today) => occurrences
      .where(
        (o) => o.statusAt(today) == BillOccurrenceDisplayStatus.overdue,
      )
      .toList();

  int overdueCountAt(Jalali today) => overdueOccurrencesAt(today).length;

  bool hasOverdueAt(Jalali today) => overdueCountAt(today) > 0;

  int maxOverdueDaysAt(Jalali today) {
    var maxDays = 0;
    for (final occ in occurrences) {
      final d = occ.overdueDaysAt(today);
      if (d > maxDays) maxDays = d;
    }
    return maxDays;
  }

  /// Oldest pending occurrence first (overdue first, then upcoming).
  BillOccurrenceEntity? get nextPendingOccurrence {
    final pending = occurrences.where((o) => o.isPending).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    if (pending.isEmpty) return null;
    return pending.first;
  }

  BillOccurrenceEntity? currentMonthOccurrenceAt(Jalali today) {
    final key = JalaliDateUtils.periodKeyFromJalali(today);
    for (final occ in occurrences) {
      if (occ.periodKey == key) return occ;
    }
    return null;
  }

  BillOccurrenceEntity? get latestOccurrence {
    if (occurrences.isEmpty) return null;
    final sorted = [...occurrences]
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    return sorted.first;
  }

  /// Seasonal / historical estimate for variable bills:
  /// 1) Same Jalali month in previous paid history, else
  /// 2) Average of up to last 3 paid occurrences, else
  /// 3) `bill.defaultAmount`.
  int estimateForMonth(int jalaliMonth) {
    final paid = occurrences.where((o) => o.isPaid && o.paidAmount > 0).toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    if (paid.isEmpty) return bill.defaultAmount;

    for (final occ in paid) {
      if (occ.jalaliMonthFromPeriodKey == jalaliMonth) {
        return occ.paidAmount;
      }
    }

    final recent = paid.take(3).toList();
    final sum = recent.fold<int>(0, (s, o) => s + o.paidAmount);
    return (sum / recent.length).round();
  }

  int effectiveAmountFor(BillOccurrenceEntity occ) {
    if (occ.expectedAmount > 0) return occ.expectedAmount;
    final month = occ.jalaliMonthFromPeriodKey ?? occ.dueJalali.month;
    return estimateForMonth(month);
  }

  int get monthlyEquivalentAmount {
    final base = bill.defaultAmount > 0
        ? bill.defaultAmount
        : estimateForMonth(JalaliDateUtils.todayJalali().month);
    if (base <= 0) return 0;
    return math.max(1, (base / bill.billingCycle.monthStep).round());
  }

  @override
  List<Object?> get props => [bill, occurrences];
}
