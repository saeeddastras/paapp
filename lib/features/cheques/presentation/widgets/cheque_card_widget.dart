import 'dart:io';

import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class ChequeCardWidget extends StatelessWidget {
  final ChequeEntity cheque;
  final String Function(int amount) formatAmount;
  final String? accountName;
  final String? personName;
  final ImageStorageService imageStorageService;
  final VoidCallback onPass;
  final VoidCallback onBounce;
  final VoidCallback onReturn;
  final VoidCallback onRevertPending;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ChequeCardWidget({
    super.key,
    required this.cheque,
    required this.formatAmount,
    this.accountName,
    this.personName,
    required this.imageStorageService,
    required this.onPass,
    required this.onBounce,
    required this.onReturn,
    required this.onRevertPending,
    required this.onEdit,
    required this.onDelete,
  });

  Future<void> _showChequeImage(BuildContext context, File file) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: Image.file(
                file,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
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

  String _relativeDueText() {
    if (!cheque.status.isPending) return cheque.status.label;
    final offset = cheque.daysOffsetFromToday;
    if (offset == 0) return 'سررسید امروز';
    if (offset < 0) {
      return '${JalaliDateUtils.toPersianDigits('${offset.abs()}')} روز گذشته';
    }
    return '${JalaliDateUtils.toPersianDigits('$offset')} روز مانده';
  }

  @override
  Widget build(BuildContext context) {
    final statusBadge = _statusColors(cheque);
    final isIssued = cheque.type.isIssued;
    final typeBg = isIssued ? BgColor.dangerLight : BgColor.successLight;
    final typeFg = isIssued ? ContentColor.danger : ContentColor.success;
    final typeIcon =
        isIssued ? Icons.north_east_rounded : Icons.south_west_rounded;

    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: typeBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(typeIcon, size: 20, color: typeFg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t4(
                      text: '${cheque.type.label} • ${cheque.bankName}',
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    UiText.caption(
                      text:
                          'سررسید: ${JalaliDateUtils.formatEpoch(cheque.dueDate)} • ${_relativeDueText()}',
                      color: cheque.isOverdue
                          ? ContentColor.danger
                          : ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBadge.$1,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: UiText.tiny(
                  text: cheque.status.label,
                  color: statusBadge.$2,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          Container(
            padding: const EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: BgColor.third,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: UiText.t3(
                      text: formatAmount(cheque.amount),
                      color: cheque.status.isPassed
                          ? ContentColor.success
                          : (isIssued
                              ? ContentColor.first
                              : ContentColor.success),
                      maxLines: 1,
                    ),
                  ),
                ),
                if (cheque.sayadiId != null &&
                    cheque.sayadiId!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: UiText.caption(
                      text:
                          'صیاد: ${JalaliDateUtils.toPersianDigits(cheque.sayadiId!)}',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!cheque.isSayadRegistered ||
              accountName != null ||
              personName != null ||
              cheque.isLinkedToCommitment) ...[
            const UiSpace.vertical(space: Space.s8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (!cheque.isSayadRegistered && cheque.isActiveCommitment)
                  _ChipTagWidget(
                    icon: Icons.warning_amber_rounded,
                    label: AppStrings.chequeSayadUnregisteredWarning,
                    bgColor: BgColor.warningLight,
                    fgColor: ContentColor.warning,
                  ),
                if (cheque.installmentId != null)
                  _ChipTagWidget(
                    icon: Icons.link_rounded,
                    label: 'متصل به قسط',
                    bgColor: BgColor.infoLight,
                    fgColor: ContentColor.info,
                  ),
                if (cheque.billOccurrenceId != null)
                  _ChipTagWidget(
                    icon: Icons.link_rounded,
                    label: 'متصل به هزینه ثابت',
                    bgColor: BgColor.infoLight,
                    fgColor: ContentColor.info,
                  ),
                if (accountName != null)
                  _ChipTagWidget(
                    icon: Icons.account_balance_outlined,
                    label: accountName!,
                    bgColor: BgColor.third,
                    fgColor: ContentColor.first,
                  ),
                if (personName != null)
                  _ChipTagWidget(
                    icon: Icons.person_outline_rounded,
                    label: personName!,
                    bgColor: BgColor.third,
                    fgColor: ContentColor.first,
                  ),
              ],
            ),
          ],
          if (cheque.note != null && cheque.note!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s6),
            UiText.caption(
              text: cheque.note!,
              color: ContentColor.second,
              maxLines: 2,
              textOverflow: TextOverflow.ellipsis,
            ),
          ],
          const UiSpace.vertical(space: Space.s10),
          Container(height: 1, color: BorderColor.first),
          const UiSpace.vertical(space: Space.s8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.start,
            children: [
              if (cheque.status.isPending || cheque.status.isBounced)
                UiFilledButton.icon(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onPass,
                  icon: const Icon(Icons.check_rounded, size: 15),
                  label: UiText.caption(
                    text: AppStrings.chequePassAction,
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                  ),
                ),
              if (cheque.status.isPending)
                UiOutlinedButton(
                  size: UiSize.small,
                  fitContent: true,
                  borderColor: BorderColor.danger,
                  foregroundColor: ContentColor.danger,
                  onPressed: onBounce,
                  child: UiText.caption(
                    text: AppStrings.chequeBounceAction,
                    color: ContentColor.danger,
                    maxLines: 1,
                  ),
                ),
              if (cheque.status.isPending || cheque.status.isBounced)
                UiOutlinedButton(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onReturn,
                  child: UiText.caption(
                    text: AppStrings.chequeReturnAction,
                    color: ContentColor.second,
                    maxLines: 1,
                  ),
                ),
              if (cheque.status.isPassed ||
                  cheque.status.isBounced ||
                  cheque.status.isReturned)
                UiOutlinedButton.icon(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onRevertPending,
                  icon: const Icon(Icons.undo_rounded, size: 15),
                  label: UiText.caption(
                    text: AppStrings.chequeRevertPendingAction,
                    color: ContentColor.primary,
                    maxLines: 1,
                  ),
                ),
              if (cheque.receiptPath != null && cheque.receiptPath!.isNotEmpty)
                FutureBuilder<File?>(
                  future:
                      imageStorageService.resolveReceiptFile(cheque.receiptPath),
                  builder: (context, snapshot) {
                    final file = snapshot.data;
                    if (file == null) return const SizedBox.shrink();
                    return UiOutlinedButton.icon(
                      size: UiSize.small,
                      fitContent: true,
                      icon: const Icon(Icons.image_outlined, size: 15),
                      label: UiText.caption(
                        text: 'تصویر چک',
                        color: ContentColor.primary,
                        maxLines: 1,
                      ),
                      onPressed: () => _showChequeImage(context, file),
                    );
                  },
                ),
              UiTextButton(
                size: UiSize.small,
                fitContent: true,
                onPressed: onEdit,
                child: UiText.caption(
                  text: AppStrings.edit,
                  color: ContentColor.primary,
                  maxLines: 1,
                ),
              ),
              UiTextButton(
                size: UiSize.small,
                fitContent: true,
                foregroundColor: ContentColor.danger,
                onPressed: onDelete,
                child: UiText.caption(
                  text: AppStrings.delete,
                  color: ContentColor.danger,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static (Color, Color) _statusColors(ChequeEntity ch) {
    return switch (ch.status) {
      ChequeStatus.passed => (BgColor.successLight, ContentColor.success),
      ChequeStatus.bounced => (BgColor.dangerLight, ContentColor.danger),
      ChequeStatus.returned => (BgColor.third, ContentColor.second),
      ChequeStatus.pending => ch.isOverdue
          ? (BgColor.dangerLight, ContentColor.danger)
          : ch.isDueToday
              ? (BgColor.warningLight, ContentColor.warning)
              : (BgColor.primaryLight, ContentColor.primary),
    };
  }
}

class _ChipTagWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _ChipTagWidget({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 4),
          Flexible(
            child: UiText.tiny(
              text: label,
              color: fgColor,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
