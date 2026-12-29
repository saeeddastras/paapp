import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';

class InstallmentPlanSummaryEntity extends Equatable {
  final InstallmentPlanEntity plan;
  final List<InstallmentEntity> installments;
  final bool hasEarlySettlement;
  final int receiptCount;

  const InstallmentPlanSummaryEntity({
    required this.plan,
    required this.installments,
    this.hasEarlySettlement = false,
    this.receiptCount = 0,
  });

  int get paidCount => installments.where((i) => i.isSettled).length;

  int get totalCount =>
      installments.isNotEmpty ? installments.length : plan.totalCount;

  double get progress =>
      totalCount == 0 ? 0 : (paidCount / totalCount).clamp(0.0, 1.0);

  int get totalPaid => installments.fold<int>(0, (s, i) => s + i.paidAmount);

  int get totalWaived =>
      installments.fold<int>(0, (s, i) => s + i.waivedAmount);

  int get totalRemaining => plan.isCancelled
      ? 0
      : installments.fold<int>(0, (s, i) => s + i.remainingAmount);

  int get registeredSayadiCount => installments
      .where((i) => (i.chequeSayadiId ?? '').trim().isNotEmpty)
      .length;

  int get openInstallmentsCount =>
      installments.where((i) => !i.isSettled).length;

  int get openMissingSayadiCount => installments
      .where(
        (i) => !i.isSettled && (i.chequeSayadiId ?? '').trim().isEmpty,
      )
      .length;

  int overdueCountAt(Jalali today) {
    if (plan.isCancelled) return 0;
    return installments
        .where((i) => i.statusAt(today) == InstallmentStatus.overdue)
        .length;
  }

  int maxOverdueDaysAt(Jalali today) {
    if (plan.isCancelled) return 0;
    var maxDays = 0;
    for (final item in installments) {
      final d = item.overdueDaysAt(today);
      if (d > maxDays) maxDays = d;
    }
    return maxDays;
  }

  bool hasOverdueAt(Jalali today) => overdueCountAt(today) > 0;

  InstallmentEntity? get nextOpenInstallment {
    if (plan.isCancelled) return null;
    for (final item in installments) {
      if (!item.isSettled) return item;
    }
    return null;
  }

  int? get lastDueDateEpoch {
    if (installments.isEmpty) return null;
    return installments.map((e) => e.dueDate).reduce(math.max);
  }

  bool get isAllSettled =>
      !plan.isCancelled &&
      (plan.isCompleted ||
          (installments.isNotEmpty && installments.every((i) => i.isSettled)));

  Jalali get today => JalaliDateUtils.todayJalali();

  @override
  List<Object?> get props => [
        plan,
        installments,
        hasEarlySettlement,
        receiptCount,
      ];
}
