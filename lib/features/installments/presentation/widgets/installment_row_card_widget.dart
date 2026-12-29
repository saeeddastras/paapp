import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/presentation/widgets/installment_status_badge_widget.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class InstallmentRowCardWidget extends StatelessWidget {
  final InstallmentEntity installment;
  final double? annualPenaltyRate;
  final bool hasReceipt;
  final int paymentsCount;
  final bool showChequeStatus;
  final ChequeEntity? linkedCheque;
  final VoidCallback onPayOrHistory;
  final VoidCallback onEdit;

  const InstallmentRowCardWidget({
    super.key,
    required this.installment,
    this.annualPenaltyRate,
    required this.hasReceipt,
    required this.paymentsCount,
    this.showChequeStatus = false,
    this.linkedCheque,
    required this.onPayOrHistory,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final today = JalaliDateUtils.todayJalali();
    final status = installment.statusAt(today);
    final overdueDays = installment.overdueDaysAt(today);
    final penalty = installment.estimatedPenaltyAt(today, annualPenaltyRate);
    final (Color tintBg, Color tintFg) = _statusTint(status);

    final settledPart = installment.paidAmount + installment.waivedAmount;
    final showProgress = settledPart > 0 && !installment.isSettled;
    final progress = installment.amount <= 0
        ? 0.0
        : (settledPart / installment.amount).clamp(0.0, 1.0);

    final sayadiId = installment.chequeSayadiId?.trim() ?? '';
    final note = installment.note?.trim() ?? '';
    final details = <Widget>[
      if (installment.paidAmount > 0)
        _InstallmentInfoRowWidget(
          icon: Icons.check_circle_outline_rounded,
          label:
              'پرداخت‌شده (${JalaliDateUtils.toPersianDigits(paymentsCount.toString())} نوبت)',
          value: CurrencyFormatter.format(installment.paidAmount),
          color: ContentColor.success,
          iconColor: IconColor.success,
        ),
      if (installment.waivedAmount > 0)
        _InstallmentInfoRowWidget(
          icon: Icons.volunteer_activism_outlined,
          label: 'بخشودگی',
          value: CurrencyFormatter.format(installment.waivedAmount),
          color: ContentColor.info,
          iconColor: IconColor.info,
        ),
      if (penalty > 0)
        _InstallmentInfoRowWidget(
          icon: Icons.warning_amber_rounded,
          label: 'جریمه تخمینی دیرکرد',
          value: CurrencyFormatter.format(penalty),
          color: ContentColor.danger,
          iconColor: IconColor.danger,
        ),
      if (sayadiId.isNotEmpty)
        _InstallmentInfoRowWidget(
          icon: Icons.confirmation_number_outlined,
          label: 'شناسه صیادی',
          value: JalaliDateUtils.toPersianDigits(sayadiId),
          color: ContentColor.first,
          iconColor: IconColor.second,
        )
      else if (showChequeStatus && !installment.isSettled)
        _InstallmentInfoRowWidget(
          icon: Icons.confirmation_number_outlined,
          label: 'چک صیادی',
          value: 'ثبت نشده',
          color: ContentColor.warning,
          iconColor: IconColor.warning,
        ),
      if (linkedCheque != null)
        _InstallmentInfoRowWidget(
          icon: Icons.receipt_outlined,
          label: 'وضعیت چک متصل',
          value: linkedCheque!.status.label,
          color: linkedCheque!.status.isPassed
              ? ContentColor.success
              : linkedCheque!.status.isBounced
                  ? ContentColor.danger
                  : linkedCheque!.status.isReturned
                      ? ContentColor.second
                      : ContentColor.primary,
          iconColor: linkedCheque!.status.isPassed
              ? IconColor.success
              : linkedCheque!.status.isBounced
                  ? IconColor.danger
                  : IconColor.primary,
        ),
      if (hasReceipt)
        _InstallmentInfoRowWidget(
          icon: Icons.attach_file_rounded,
          label: 'رسید پرداخت',
          value: 'پیوست شده',
          color: ContentColor.primary,
          iconColor: IconColor.primary,
        ),
      if (note.isNotEmpty)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.sticky_note_2_outlined,
              size: 16,
              color: IconColor.second,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: UiText.caption(
                text: note,
                color: ContentColor.second,
                maxLines: 2,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
    ];

    return UiCard.medium(
      onTap: onPayOrHistory,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header: number badge • due date • status ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _InstallmentNumberBadgeWidget(
                number: installment.installmentNumber,
                background: tintBg,
                foreground: tintFg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UiText.caption(
                      text: 'تاریخ سررسید',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          size: 16,
                          color: tintFg,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: UiText.t5(
                            text: JalaliDateUtils.formatEpoch(
                              installment.dueDate,
                            ),
                            color: ContentColor.first,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: InstallmentStatusBadgeWidget(
                    status: status,
                    overdueDays: overdueDays,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Amount block ──
          Container(
            padding: const EdgeInsetsDirectional.all(12),
            decoration: BoxDecoration(
              color: BgColor.third,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BorderColor.first),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _AmountColumnWidget(
                        label: 'مبلغ قسط',
                        value: CurrencyFormatter.format(installment.amount),
                        valueColor: installment.isSettled
                            ? ContentColor.success
                            : ContentColor.first,
                        prominent: true,
                        alignEnd: false,
                      ),
                    ),
                    if (showProgress) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _AmountColumnWidget(
                          label: 'مانده',
                          value: CurrencyFormatter.format(
                            installment.remainingAmount,
                          ),
                          valueColor: ContentColor.warning,
                          prominent: false,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ],
                ),
                if (showProgress) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: BgColor.second,
                      valueColor: AlwaysStoppedAnimation<Color>(BgColor.info),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── Breakdown details ──
          if (details.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < details.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              details[i],
            ],
          ],

          // ── Footer actions ──
          const SizedBox(height: 12),
          Container(height: 1, color: BorderColor.first),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: installment.isSettled
                    ? UiOutlinedButton.icon(
                        size: UiSize.small,
                        expanded: true,
                        onPressed: onPayOrHistory,
                        icon: const Icon(Icons.receipt_long_outlined, size: 16),
                        label: UiText.caption(
                          text: 'پرداخت‌ها و رسید',
                          color: ContentColor.primary,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      )
                    : UiFilledButton.icon(
                        size: UiSize.small,
                        expanded: true,
                        onPressed: onPayOrHistory,
                        icon: Icon(
                          installment.hasPartialPayment
                              ? Icons.playlist_add_check_rounded
                              : Icons.payments_outlined,
                          size: 16,
                        ),
                        label: UiText.caption(
                          text: installment.hasPartialPayment
                              ? 'تکمیل پرداخت'
                              : 'ثبت پرداخت',
                          color: ContentColor.onPrimary,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              UiOutlinedButton.icon(
                size: UiSize.small,
                fitContent: true,
                borderColor: BorderColor.first,
                foregroundColor: ContentColor.second,
                onPressed: onEdit,
                icon: Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: IconColor.second,
                ),
                label: UiText.caption(
                  text: AppStrings.edit,
                  color: ContentColor.second,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static (Color, Color) _statusTint(InstallmentStatus status) {
    return switch (status) {
      InstallmentStatus.paid => (BgColor.successLight, ContentColor.success),
      InstallmentStatus.overdue => (BgColor.dangerLight, ContentColor.danger),
      InstallmentStatus.dueToday => (
          BgColor.warningLight,
          ContentColor.warning,
        ),
      InstallmentStatus.partiallyPaid => (
          BgColor.infoLight,
          ContentColor.info,
        ),
      InstallmentStatus.upcoming => (
          BgColor.primaryLight,
          ContentColor.primary,
        ),
    };
  }
}

class _InstallmentNumberBadgeWidget extends StatelessWidget {
  final int number;
  final Color background;
  final Color foreground;

  const _InstallmentNumberBadgeWidget({
    required this.number,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UiText.tiny(text: 'قسط', color: foreground, maxLines: 1),
            UiText.t5(
              text: JalaliDateUtils.toPersianDigits(number.toString()),
              color: foreground,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountColumnWidget extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool prominent;
  final bool alignEnd;

  const _AmountColumnWidget({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.prominent,
    required this.alignEnd,
  });

  @override
  Widget build(BuildContext context) {
    final alignment = alignEnd
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        UiText.caption(
          text: label,
          color: ContentColor.second,
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: prominent
              ? UiText.t3(text: value, color: valueColor, maxLines: 1)
              : UiText.t5(text: value, color: valueColor, maxLines: 1),
        ),
      ],
    );
  }
}

class _InstallmentInfoRowWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color iconColor;

  const _InstallmentInfoRowWidget({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          flex: 5,
          child: UiText.caption(
            text: label,
            color: ContentColor.second,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: UiText.caption(
                text: value,
                color: color,
                maxLines: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
