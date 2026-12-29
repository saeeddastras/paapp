import 'dart:io';

import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/presentation/utils/recurring_bill_ui.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class BillOccurrenceRowWidget extends StatelessWidget {
  final BillOccurrenceEntity occurrence;
  final int effectiveExpectedAmount;
  final bool isVariableAmount;
  final String Function(int amount) formatAmount;
  final ImageStorageService imageStorageService;
  final ChequeEntity? linkedCheque;
  final bool showCreateChequeAction;
  final VoidCallback onPay;
  final VoidCallback onRollback;
  final VoidCallback onSkip;
  final VoidCallback onUnskip;
  final VoidCallback onEditAmount;
  final VoidCallback? onCreateCheque;

  const BillOccurrenceRowWidget({
    super.key,
    required this.occurrence,
    required this.effectiveExpectedAmount,
    required this.isVariableAmount,
    required this.formatAmount,
    required this.imageStorageService,
    this.linkedCheque,
    this.showCreateChequeAction = false,
    required this.onPay,
    required this.onRollback,
    required this.onSkip,
    required this.onUnskip,
    required this.onEditAmount,
    this.onCreateCheque,
  });

  Future<void> _showReceiptDialog(BuildContext context, File file) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(8),
              child: UiTextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: UiText.t4(
                  text: AppStrings.close,
                  color: ContentColor.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = JalaliDateUtils.todayJalali();
    final status = occurrence.statusAt(today);
    final overdueDays = occurrence.overdueDaysAt(today);
    final periodTitle = RecurringBillUi.formatPeriodKey(occurrence.periodKey);
    final statusBg = RecurringBillUi.statusBgColor(status);
    final statusColor = RecurringBillUi.statusTextColor(status);

    final amountLabel = occurrence.isPaid
        ? formatAmount(occurrence.paidAmount)
        : (effectiveExpectedAmount > 0
            ? (occurrence.expectedAmount == 0 && isVariableAmount
                ? 'برآورد ~ ${formatAmount(effectiveExpectedAmount)}'
                : formatAmount(effectiveExpectedAmount))
            : 'مبلغ متغیر');

    final statusText = status == BillOccurrenceDisplayStatus.overdue
        ? '${JalaliDateUtils.toPersianDigits('$overdueDays')} روز تاخیر'
        : status.label;

    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t4(
                      text: periodTitle,
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    UiText.caption(
                      text:
                          'سررسید: ${JalaliDateUtils.formatEpoch(occurrence.dueDate)}',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Flexible(
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: UiText.caption(
                    text: statusText,
                    color: statusColor,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: UiText.t4(
                    text: amountLabel,
                    color: occurrence.isPaid
                        ? ContentColor.success
                        : occurrence.isSkipped
                            ? ContentColor.second
                            : ContentColor.first,
                    maxLines: 1,
                  ),
                ),
              ),
              if (occurrence.paidDate != null) ...[
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: UiText.tiny(
                    text:
                        'پرداخت: ${JalaliDateUtils.formatEpoch(occurrence.paidDate!)}',
                    color: ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          if (occurrence.trackingCode != null &&
              occurrence.trackingCode!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.tiny(
              text: 'کد پیگیری: ${occurrence.trackingCode}',
              color: ContentColor.second,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ],
          if (occurrence.note != null && occurrence.note!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.tiny(
              text: occurrence.note!,
              color: ContentColor.second,
              maxLines: 2,
              textOverflow: TextOverflow.ellipsis,
            ),
          ],
          if (linkedCheque != null) ...[
            const UiSpace.vertical(space: Space.s6),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: linkedCheque!.status.isPassed
                    ? BgColor.successLight
                    : linkedCheque!.status.isBounced
                        ? BgColor.dangerLight
                        : BgColor.infoLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 14,
                    color: linkedCheque!.status.isPassed
                        ? IconColor.success
                        : linkedCheque!.status.isBounced
                            ? IconColor.danger
                            : IconColor.info,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: UiText.tiny(
                      text:
                          'چک متصل (${linkedCheque!.bankName}) • ${linkedCheque!.status.label}',
                      color: linkedCheque!.status.isPassed
                          ? ContentColor.success
                          : linkedCheque!.status.isBounced
                              ? ContentColor.danger
                              : ContentColor.info,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const UiSpace.vertical(space: Space.s8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (occurrence.isPending) ...[
                UiFilledButton.icon(
                  size: UiSize.small,
                  fitContent: true,
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: UiText.caption(
                    text: AppStrings.billPayAction,
                    color: ContentColor.onPrimary,
                  ),
                  onPressed: onPay,
                ),
                UiOutlinedButton(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onEditAmount,
                  child: UiText.caption(
                    text: 'ویرایش مبلغ',
                    color: ContentColor.primary,
                  ),
                ),
                if (showCreateChequeAction &&
                    linkedCheque == null &&
                    onCreateCheque != null)
                  UiOutlinedButton.icon(
                    size: UiSize.small,
                    fitContent: true,
                    icon: const Icon(
                      Icons.confirmation_number_outlined,
                      size: 15,
                    ),
                    label: UiText.caption(
                      text: AppStrings.addChequeFab,
                      color: ContentColor.primary,
                    ),
                    onPressed: onCreateCheque,
                  ),
                UiTextButton(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onSkip,
                  child: UiText.caption(
                    text: 'رد کردن',
                    color: ContentColor.second,
                  ),
                ),
              ] else if (occurrence.isPaid) ...[
                UiTextButton(
                  size: UiSize.small,
                  fitContent: true,
                  foregroundColor: ContentColor.danger,
                  onPressed: onRollback,
                  child: UiText.caption(
                    text: AppStrings.rollbackPayment,
                    color: ContentColor.danger,
                  ),
                ),
                if (occurrence.receiptPath != null &&
                    occurrence.receiptPath!.isNotEmpty)
                  FutureBuilder<File?>(
                    future: imageStorageService.resolveReceiptFile(
                      occurrence.receiptPath,
                    ),
                    builder: (context, snapshot) {
                      final file = snapshot.data;
                      if (file == null) return const SizedBox.shrink();
                      return UiOutlinedButton.icon(
                        size: UiSize.small,
                        fitContent: true,
                        icon: const Icon(Icons.receipt_long_outlined, size: 16),
                        label: UiText.caption(
                          text: 'مشاهده رسید',
                          color: ContentColor.primary,
                        ),
                        onPressed: () => _showReceiptDialog(context, file),
                      );
                    },
                  ),
              ] else if (occurrence.isSkipped) ...[
                UiOutlinedButton(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onUnskip,
                  child: UiText.caption(
                    text: AppStrings.billUnskipAction,
                    color: ContentColor.primary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
