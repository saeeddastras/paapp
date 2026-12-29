import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';

class GeneratedInstallmentRow {
  final int installmentNumber;
  final int amount;
  final int dueDateEpoch;
  final bool isInitiallyPaid;
  final String? chequeSayadiId;

  const GeneratedInstallmentRow({
    required this.installmentNumber,
    required this.amount,
    required this.dueDateEpoch,
    this.isInitiallyPaid = false,
    this.chequeSayadiId,
  });

  Jalali get dueJalali => JalaliDateUtils.jalaliFromEpoch(dueDateEpoch);

  GeneratedInstallmentRow copyWith({
    int? installmentNumber,
    int? amount,
    int? dueDateEpoch,
    bool? isInitiallyPaid,
    String? chequeSayadiId,
    bool clearChequeSayadiId = false,
  }) {
    return GeneratedInstallmentRow(
      installmentNumber: installmentNumber ?? this.installmentNumber,
      amount: amount ?? this.amount,
      dueDateEpoch: dueDateEpoch ?? this.dueDateEpoch,
      isInitiallyPaid: isInitiallyPaid ?? this.isInitiallyPaid,
      chequeSayadiId:
          clearChequeSayadiId ? null : (chequeSayadiId ?? this.chequeSayadiId),
    );
  }
}

abstract final class JalaliScheduleGenerator {
  static List<GeneratedInstallmentRow> generate({
    required int totalCount,
    required int installmentAmount,
    int? totalAmount,
    required Jalali firstDueDate,
    required InstallmentIntervalType intervalType,
    int customIntervalDays = 30,
    int initialPaidCount = 0,
    bool anchorDateIsFirstUnpaid = false,
    Map<int, String>? sayadiByInstallmentNumber,
  }) {
    if (totalCount <= 0 || installmentAmount <= 0) {
      return const [];
    }

    final clampedPaidCount = initialPaidCount.clamp(0, totalCount);
    final shiftOffset =
        (anchorDateIsFirstUnpaid &&
                clampedPaidCount > 0 &&
                clampedPaidCount < totalCount)
            ? clampedPaidCount
            : 0;

    final preferredDay = firstDueDate.day;
    final rows = <GeneratedInstallmentRow>[];

    final effectiveTotal = totalAmount ?? (installmentAmount * totalCount);
    final baseSumBeforeLast = installmentAmount * (totalCount - 1);
    final lastAmountCandidate = effectiveTotal - baseSumBeforeLast;
    final useAdjustedLast =
        totalAmount != null && lastAmountCandidate > 0 && totalCount > 1;

    for (var i = 0; i < totalCount; i++) {
      final stepIndex = i - shiftOffset;
      final Jalali dueJalali;
      switch (intervalType) {
        case InstallmentIntervalType.monthly:
          dueJalali = JalaliDateUtils.addMonthsWithClamping(
            firstDueDate,
            stepIndex,
            preferredDay: preferredDay,
          );
        case InstallmentIntervalType.bimonthly:
          dueJalali = JalaliDateUtils.addMonthsWithClamping(
            firstDueDate,
            stepIndex * 2,
            preferredDay: preferredDay,
          );
        case InstallmentIntervalType.custom:
          dueJalali = JalaliDateUtils.addDays(
            firstDueDate,
            stepIndex * customIntervalDays,
          );
      }

      final amount = (i == totalCount - 1 && useAdjustedLast)
          ? lastAmountCandidate
          : installmentAmount;

      final number = i + 1;
      final sayadiRaw = sayadiByInstallmentNumber?[number]?.trim();

      rows.add(
        GeneratedInstallmentRow(
          installmentNumber: number,
          amount: amount,
          dueDateEpoch: JalaliDateUtils.epochFromJalali(dueJalali),
          isInitiallyPaid: i < clampedPaidCount,
          chequeSayadiId:
              (sayadiRaw == null || sayadiRaw.isEmpty) ? null : sayadiRaw,
        ),
      );
    }

    return rows;
  }
}
