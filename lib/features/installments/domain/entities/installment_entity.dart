import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class InstallmentEntity extends Equatable {
  final int? id;
  final int planId;
  final int installmentNumber;
  final int amount;
  final int paidAmount;
  final int waivedAmount;
  final int dueDate;
  final String? chequeSayadiId;
  final String? note;

  const InstallmentEntity({
    this.id,
    required this.planId,
    required this.installmentNumber,
    required this.amount,
    this.paidAmount = 0,
    this.waivedAmount = 0,
    required this.dueDate,
    this.chequeSayadiId,
    this.note,
  });

  int get remainingAmount => math.max(0, amount - paidAmount - waivedAmount);

  bool get isSettled => remainingAmount == 0;

  bool get hasPartialPayment => paidAmount > 0 && remainingAmount > 0;

  Jalali get dueJalali => JalaliDateUtils.jalaliFromEpoch(dueDate);

  InstallmentStatus statusAt(Jalali today) {
    if (remainingAmount == 0) {
      return InstallmentStatus.paid;
    }
    final cmp = JalaliDateUtils.compareJalaliDay(dueJalali, today);
    if (cmp < 0) {
      return InstallmentStatus.overdue;
    }
    if (paidAmount > 0) {
      return InstallmentStatus.partiallyPaid;
    }
    if (cmp == 0) {
      return InstallmentStatus.dueToday;
    }
    return InstallmentStatus.upcoming;
  }

  int overdueDaysAt(Jalali today) {
    if (remainingAmount == 0) return 0;
    return math.max(0, JalaliDateUtils.daysBetweenJalali(dueJalali, today));
  }

  int estimatedPenaltyAt(Jalali today, double? annualPenaltyRate) {
    if (annualPenaltyRate == null || annualPenaltyRate <= 0) return 0;
    final days = overdueDaysAt(today);
    if (days <= 0 || remainingAmount <= 0) return 0;
    return (remainingAmount * (annualPenaltyRate / 100.0) * (days / 365.0))
        .floor();
  }

  InstallmentEntity copyWith({
    int? id,
    int? planId,
    int? installmentNumber,
    int? amount,
    int? paidAmount,
    int? waivedAmount,
    int? dueDate,
    String? chequeSayadiId,
    String? note,
  }) {
    return InstallmentEntity(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      waivedAmount: waivedAmount ?? this.waivedAmount,
      dueDate: dueDate ?? this.dueDate,
      chequeSayadiId: chequeSayadiId ?? this.chequeSayadiId,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
        id,
        planId,
        installmentNumber,
        amount,
        paidAmount,
        waivedAmount,
        dueDate,
        chequeSayadiId,
        note,
      ];
}
