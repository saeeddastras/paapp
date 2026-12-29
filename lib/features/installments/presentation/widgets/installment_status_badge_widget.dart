import 'package:flutter/material.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class InstallmentStatusBadgeWidget extends StatelessWidget {
  final InstallmentStatus status;
  final int overdueDays;

  const InstallmentStatusBadgeWidget({
    super.key,
    required this.status,
    this.overdueDays = 0,
  });

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, String label) = switch (status) {
      InstallmentStatus.paid => (
          BgColor.successLight,
          ContentColor.success,
          status.label,
        ),
      InstallmentStatus.partiallyPaid => (
          BgColor.infoLight,
          ContentColor.info,
          status.label,
        ),
      InstallmentStatus.overdue => (
          BgColor.dangerLight,
          ContentColor.danger,
          overdueDays > 0
              ? '${status.label} (${JalaliDateUtils.toPersianDigits(overdueDays.toString())} روز)'
              : status.label,
        ),
      InstallmentStatus.dueToday => (
          BgColor.warningLight,
          ContentColor.warning,
          status.label,
        ),
      InstallmentStatus.upcoming => (
          BgColor.third,
          ContentColor.second,
          status.label,
        ),
    };

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: UiText.caption(
        text: label,
        color: fg,
        maxLines: 1,
        textOverflow: TextOverflow.ellipsis,
      ),
    );
  }
}
