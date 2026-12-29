import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class BillOccurrenceEntity extends Equatable {
  final int? id;
  final int billId;
  final String periodKey;
  final int dueDate;
  final int expectedAmount;
  final int paidAmount;
  final BillOccurrenceStatus status;
  final int? paidDate;
  final String? trackingCode;
  final String? receiptPath;
  final int? linkedAccountTxId;
  final String? note;

  const BillOccurrenceEntity({
    this.id,
    required this.billId,
    required this.periodKey,
    required this.dueDate,
    required this.expectedAmount,
    this.paidAmount = 0,
    this.status = BillOccurrenceStatus.pending,
    this.paidDate,
    this.trackingCode,
    this.receiptPath,
    this.linkedAccountTxId,
    this.note,
  });

  bool get isPending => status == BillOccurrenceStatus.pending;
  bool get isPaid => status == BillOccurrenceStatus.paid;
  bool get isSkipped => status == BillOccurrenceStatus.skipped;

  Jalali get dueJalali => JalaliDateUtils.jalaliFromEpoch(dueDate);

  int? get jalaliMonthFromPeriodKey {
    final parts = periodKey.split('-');
    if (parts.length != 2) return null;
    return int.tryParse(parts[1]);
  }

  BillOccurrenceDisplayStatus statusAt(Jalali today) {
    if (isPaid) return BillOccurrenceDisplayStatus.paid;
    if (isSkipped) return BillOccurrenceDisplayStatus.skipped;
    final cmp = JalaliDateUtils.compareJalaliDay(dueJalali, today);
    if (cmp < 0) return BillOccurrenceDisplayStatus.overdue;
    if (cmp == 0) return BillOccurrenceDisplayStatus.dueToday;
    return BillOccurrenceDisplayStatus.upcoming;
  }

  int overdueDaysAt(Jalali today) {
    if (statusAt(today) != BillOccurrenceDisplayStatus.overdue) return 0;
    return math.max(0, JalaliDateUtils.daysBetweenJalali(dueJalali, today));
  }

  @override
  List<Object?> get props => [
        id,
        billId,
        periodKey,
        dueDate,
        expectedAmount,
        paidAmount,
        status,
        paidDate,
        trackingCode,
        receiptPath,
        linkedAccountTxId,
        note,
      ];
}
