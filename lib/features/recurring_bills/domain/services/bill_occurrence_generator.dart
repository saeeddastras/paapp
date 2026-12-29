import 'dart:math' as math;

import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

abstract final class BillOccurrenceGenerator {
  /// Generates missing [BillOccurrenceEntity] items for active [bills] in [targetMonth].
  ///
  /// Enforces:
  /// - `isActive == true`
  /// - `monthsDiff >= 0` and `monthsDiff % billingCycle.monthStep == 0`
  /// - `bill.isMonthActive(targetMonth.month)` (seasonal active months mask)
  /// - Month-End Clamping (`min(dueDayOfMonth, targetMonth.monthLength)`)
  /// - `dueJalali >= startJalali` and `dueJalali <= endJalali` (when present)
  /// - Idempotency against [existingOccurrences] by `(billId, periodKey)`
  static List<BillOccurrenceEntity> generateForMonth({
    required List<RecurringBillEntity> bills,
    required Jalali targetMonth,
    required List<BillOccurrenceEntity> existingOccurrences,
  }) {
    final periodKey = JalaliDateUtils.periodKeyFromJalali(targetMonth);
    final existingKeys = <String>{
      for (final occ in existingOccurrences) '${occ.billId}::${occ.periodKey}',
    };
    final paidByBill = <int, List<BillOccurrenceEntity>>{};
    for (final occ in existingOccurrences) {
      if (occ.isPaid && occ.paidAmount > 0) {
        paidByBill.putIfAbsent(occ.billId, () => []).add(occ);
      }
    }

    final result = <BillOccurrenceEntity>[];
    for (final bill in bills) {
      final billId = bill.id;
      if (billId == null || !bill.isActive) continue;
      if (existingKeys.contains('$billId::$periodKey')) continue;
      if (!bill.isMonthActive(targetMonth.month)) continue;

      final start = bill.startJalali;
      final monthsDiff =
          (targetMonth.year - start.year) * 12 + (targetMonth.month - start.month);
      if (monthsDiff < 0) continue;
      if (monthsDiff % bill.billingCycle.monthStep != 0) continue;

      final maxDay = Jalali(targetMonth.year, targetMonth.month, 1).monthLength;
      final clampedDay = math.min(math.max(1, bill.dueDayOfMonth), maxDay);
      final dueJalali = Jalali(targetMonth.year, targetMonth.month, clampedDay);

      if (JalaliDateUtils.compareJalaliDay(dueJalali, start) < 0) {
        continue;
      }
      final end = bill.endJalali;
      if (end != null && JalaliDateUtils.compareJalaliDay(dueJalali, end) > 0) {
        continue;
      }

      final expectedAmount = _resolveExpectedAmount(
        bill: bill,
        targetMonth: targetMonth.month,
        paidHistory: paidByBill[billId] ?? const [],
      );

      result.add(
        BillOccurrenceEntity(
          billId: billId,
          periodKey: periodKey,
          dueDate: JalaliDateUtils.epochFromJalali(dueJalali),
          expectedAmount: expectedAmount,
          paidAmount: 0,
          status: BillOccurrenceStatus.pending,
        ),
      );
      existingKeys.add('$billId::$periodKey');
    }
    return result;
  }

  /// Generates occurrences across [monthCount] consecutive Jalali months starting from [fromMonth].
  static List<BillOccurrenceEntity> generateForMonthRange({
    required List<RecurringBillEntity> bills,
    required Jalali fromMonth,
    int monthCount = 1,
    required List<BillOccurrenceEntity> existingOccurrences,
  }) {
    final accumulated = [...existingOccurrences];
    final generated = <BillOccurrenceEntity>[];
    for (var offset = 0; offset < monthCount; offset++) {
      final month = JalaliDateUtils.addMonthsWithClamping(
        Jalali(fromMonth.year, fromMonth.month, 1),
        offset,
      );
      final batch = generateForMonth(
        bills: bills,
        targetMonth: month,
        existingOccurrences: accumulated,
      );
      if (batch.isNotEmpty) {
        generated.addAll(batch);
        accumulated.addAll(batch);
      }
    }
    return generated;
  }

  static int _resolveExpectedAmount({
    required RecurringBillEntity bill,
    required int targetMonth,
    required List<BillOccurrenceEntity> paidHistory,
  }) {
    if (bill.defaultAmount > 0) return bill.defaultAmount;
    if (!bill.isVariableAmount || paidHistory.isEmpty) {
      return bill.defaultAmount;
    }
    final sorted = [...paidHistory]
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    for (final occ in sorted) {
      if (occ.jalaliMonthFromPeriodKey == targetMonth) {
        return occ.paidAmount;
      }
    }
    final recent = sorted.take(3).toList();
    final sum = recent.fold<int>(0, (s, o) => s + o.paidAmount);
    return (sum / recent.length).round();
  }
}
