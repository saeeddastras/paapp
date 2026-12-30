import 'dart:io';

import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/theme/ui_constant.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_divider.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class PersonEntryCardWidget extends StatelessWidget {
  final PersonEntryEntity entry;
  final String Function(int amount) formatAmount;
  final ImageStorageService? imageStorageService;
  final String? linkedAccountName;
  final String? targetEntryTitle;
  final bool readOnly;
  final VoidCallback? onSettleItem;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const PersonEntryCardWidget({
    super.key,
    required this.entry,
    required this.formatAmount,
    this.imageStorageService,
    this.linkedAccountName,
    this.targetEntryTitle,
    this.readOnly = false,
    this.onSettleItem,
    this.onEdit,
    this.onDelete,
  });

  Color _typeColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease => ContentColor.success,
      PersonEntryType.debtIncrease => ContentColor.danger,
      PersonEntryType.paymentMade => ContentColor.primary,
      PersonEntryType.paymentReceived => ContentColor.info,
    };
  }

  Color _typeStripeColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease => BgColor.success,
      PersonEntryType.debtIncrease => BgColor.danger,
      PersonEntryType.paymentMade => BgColor.primary,
      PersonEntryType.paymentReceived => BgColor.info,
    };
  }

  Color _typeIconColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease => IconColor.success,
      PersonEntryType.debtIncrease => IconColor.danger,
      PersonEntryType.paymentMade => IconColor.primary,
      PersonEntryType.paymentReceived => IconColor.info,
    };
  }

  Color _typeBg(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease => BgColor.successLight,
      PersonEntryType.debtIncrease => BgColor.dangerLight,
      PersonEntryType.paymentMade => BgColor.primaryLight,
      PersonEntryType.paymentReceived => BgColor.infoLight,
    };
  }

  IconData _typeIcon(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.debtIncrease => Icons.arrow_downward_rounded,
      PersonEntryType.creditIncrease => Icons.arrow_upward_rounded,
      PersonEntryType.paymentMade => Icons.task_alt_rounded,
      PersonEntryType.paymentReceived => Icons.check_circle_outline_rounded,
    };
  }

  Future<void> _showReceiptDialog(BuildContext context, File file) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: BgColor.second,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: InteractiveViewer(
                child: Image.file(file, fit: BoxFit.contain),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(8),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: UiTextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: UiText.t5(
                    text: AppStrings.close,
                    color: ContentColor.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showItemsBottomSheet(BuildContext context) async {
    final accent = _typeColor(entry.type);
    final accentBg = _typeBg(entry.type);
    final totalItemsAmount = entry.items.fold<int>(
      0,
      (sum, item) => sum + item.itemAmount,
    );

    await UiBottomSheet(
      context,
      title:
          'ریز اقلام (${JalaliDateUtils.toPersianDigits('${entry.items.length}')} مورد)',
      showClose: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: accentBg.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.t5(
                        text: entry.title,
                        color: ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const UiSpace.vertical(space: Space.s2),
                      UiText.tiny(
                        text:
                            '${entry.type.label} • ${JalaliDateUtils.formatEpoch(entry.entryDate)}',
                        color: ContentColor.second,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: UiText.t4(
                      text: formatAmount(
                        totalItemsAmount > 0 ? totalItemsAmount : entry.amount,
                      ),
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const UiSpace.vertical(space: Space.s10),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: entry.items.length,
              separatorBuilder: (_, _) => Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
                child: UiDivider.horizontal(color: BorderColor.divider),
              ),
              itemBuilder: (_, index) {
                final item = entry.items[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      child: UiText.tiny(
                        text:
                            '${JalaliDateUtils.toPersianDigits('${index + 1}')}.',
                        color: ContentColor.third,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s4),
                    Expanded(
                      flex: 5,
                      child: UiText.caption(
                        text: item.itemTitle,
                        color: ContentColor.first,
                        maxLines: 2,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Flexible(
                      flex: 4,
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: UiText.t6(
                            text: formatAmount(item.itemAmount),
                            color: ContentColor.first,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const UiSpace.vertical(space: Space.s12),
          UiDivider.horizontal(color: BorderColor.divider),
          const UiSpace.vertical(space: Space.s8),
          Row(
            children: [
              Expanded(
                child: UiText.caption(
                  text: 'جمع کل اقلام',
                  color: ContentColor.second,
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: UiText.t4(
                    text: formatAmount(totalItemsAmount),
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          _CardActionButton(
            label: AppStrings.close,
            icon: Icons.close_rounded,
            bgColor: BgColor.third,
            fgColor: ContentColor.first,
            height: 36,
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
      ),
    ).show<void>();
  }

  @override
  Widget build(BuildContext context) {
    final today = JalaliDateUtils.todayJalali();
    final isPositive = entry.signedAmount >= 0;
    final accent = _typeColor(entry.type);
    final iconAccent = _typeIconColor(entry.type);
    final accentBg = _typeBg(entry.type);
    final isSettledItem = !entry.type.isSettlement && entry.isItemSettled;
    final stripeColor =
        isSettledItem ? BgColor.success : _typeStripeColor(entry.type);
    final amountAccent = isSettledItem ? ContentColor.success : accent;
    final amountBg = (isSettledItem ? BgColor.successLight : accentBg)
        .withValues(alpha: 0.5);
    final isOverdue = entry.isOverdueAt(today);
    final isDueToday = entry.isDueTodayAt(today);
    final showSettlementProgress =
        !entry.type.isSettlement && entry.settledAmount > 0;
    final settlementRatio = entry.amount <= 0
        ? 1.0
        : (entry.settledAmount / entry.amount).clamp(0.0, 1.0);
    final settledPercent = (settlementRatio * 100).round();

    final accountBadgeText = (linkedAccountName != null &&
            linkedAccountName!.trim().isNotEmpty)
        ? (entry.type.isOutflowFromBank
            ? 'از ${linkedAccountName!.trim()}'
            : 'به ${linkedAccountName!.trim()}')
        : 'حساب بانکی';

    final metaItems = <Widget>[
      if (targetEntryTitle != null && targetEntryTitle!.trim().isNotEmpty)
        _PlainMetaItem(
          icon: Icons.subdirectory_arrow_left_rounded,
          color: ContentColor.primary,
          text: 'بابت: ${targetEntryTitle!.trim()}',
        ),
      if (entry.dueDate != null)
        _PlainMetaItem(
          icon: Icons.event_available_outlined,
          color: isOverdue
              ? ContentColor.danger
              : isDueToday
                  ? ContentColor.warning
                  : ContentColor.second,
          text: isOverdue
              ? 'معوق ${JalaliDateUtils.formatEpoch(entry.dueDate!)}'
              : isDueToday
                  ? 'وعده امروز'
                  : 'وعده ${JalaliDateUtils.formatEpoch(entry.dueDate!)}',
        ),
      if (entry.linkedAccountTxId != null)
        _PlainMetaItem(
          icon: Icons.account_balance_wallet_outlined,
          color: ContentColor.second,
          text: accountBadgeText,
        ),
      if (entry.trackingCode != null && entry.trackingCode!.trim().isNotEmpty)
        _PlainMetaItem(
          icon: Icons.tag_rounded,
          color: ContentColor.second,
          text: JalaliDateUtils.toPersianDigits(entry.trackingCode!.trim()),
        ),
    ];

    final hasNote = entry.note != null && entry.note!.trim().isNotEmpty;
    final hasReceipt = entry.receiptPath != null &&
        entry.receiptPath!.isNotEmpty &&
        imageStorageService != null;
    final hasFooterActions = (entry.hasItems) ||
        (!readOnly &&
            (onSettleItem != null || onEdit != null || onDelete != null));
    final cardRadius = UiConstantsOfCard.medium.borderRadius;

    return UiCard.medium(
      zeroPadding: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: Stack(
          children: [
            PositionedDirectional(
              top: 0,
              bottom: 0,
              start: 0,
              width: 3.5,
              child: DecoratedBox(
                decoration: BoxDecoration(color: stripeColor),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(13, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Plain Header (NO boxes around icon, type, date, meta) ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 2),
                        child: Icon(
                          _typeIcon(entry.type),
                          size: 19,
                          color: iconAccent,
                        ),
                      ),
                      const UiSpace.horizontal(space: Space.s8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            UiText.t5(
                              text: entry.title,
                              color: ContentColor.first,
                              maxLines: 2,
                              textOverflow: TextOverflow.ellipsis,
                            ),
                            const UiSpace.vertical(space: Space.s2),
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                UiText.tiny(
                                  text: entry.type.label,
                                  color: accent,
                                  maxLines: 1,
                                ),
                                UiText.tiny(
                                  text: '•',
                                  color: ContentColor.third,
                                ),
                                UiText.tiny(
                                  text: JalaliDateUtils.formatEpoch(
                                    entry.entryDate,
                                  ),
                                  color: ContentColor.second,
                                  maxLines: 1,
                                ),
                                if (isSettledItem) ...[
                                  UiText.tiny(
                                    text: '•',
                                    color: ContentColor.third,
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.verified_rounded,
                                        size: 11,
                                        color: IconColor.success,
                                      ),
                                      const UiSpace.horizontal(space: Space.s2),
                                      UiText.tiny(
                                        text: AppStrings.personItemSettledBadge,
                                        color: ContentColor.success,
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // ── Plain Meta & Receipt Line ──
                  if (metaItems.isNotEmpty || hasReceipt) ...[
                    const UiSpace.vertical(space: Space.s6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...metaItems,
                        if (hasReceipt)
                          FutureBuilder<File?>(
                            future: imageStorageService!.resolveReceiptFile(
                              entry.receiptPath,
                            ),
                            builder: (context, snapshot) {
                              final file = snapshot.data;
                              if (file == null) {
                                return const SizedBox.shrink();
                              }
                              return InkWell(
                                onTap: () => _showReceiptDialog(context, file),
                                borderRadius: BorderRadius.circular(4),
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.symmetric(
                                    vertical: 1,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.image_outlined,
                                        size: 12,
                                        color: IconColor.primary,
                                      ),
                                      const UiSpace.horizontal(space: Space.s2),
                                      UiText.tiny(
                                        text: 'مشاهده رسید',
                                        color: ContentColor.primary,
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ],

                  // ── Plain Note ──
                  if (hasNote) ...[
                    const UiSpace.vertical(space: Space.s4),
                    UiText.tiny(
                      text: entry.note!.trim(),
                      color: ContentColor.second,
                      maxLines: 2,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // ── ONLY Box on Card: Amount Hugging the Physical LEFT Edge ──
                  const UiSpace.vertical(space: Space.s8),
                  if (showSettlementProgress)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              UiText.tiny(
                                text: isSettledItem
                                    ? 'تسویه کامل'
                                    : 'مانده: ${formatAmount(entry.remainingAmount)}',
                                color: isSettledItem
                                    ? ContentColor.success
                                    : ContentColor.second,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                              const UiSpace.vertical(space: Space.s4),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        minHeight: 4,
                                        value: settlementRatio,
                                        backgroundColor: BgColor.third,
                                        color: isSettledItem
                                            ? BgColor.success
                                            : BgColor.primary,
                                      ),
                                    ),
                                  ),
                                  const UiSpace.horizontal(space: Space.s6),
                                  UiText.tiny(
                                    text:
                                        '${JalaliDateUtils.toPersianDigits('$settledPercent')}٪',
                                    color: isSettledItem
                                        ? ContentColor.success
                                        : ContentColor.primary,
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const UiSpace.horizontal(space: Space.s8),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: amountBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: amountAccent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isPositive ? '+' : '−',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    height: 1.0,
                                    color: amountAccent,
                                  ),
                                ),
                                const UiSpace.horizontal(space: Space.s4),
                                UiText.t4(
                                  text: formatAmount(entry.amount),
                                  color: amountAccent,
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: amountBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: amountAccent.withValues(alpha: 0.25),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isPositive ? '+' : '−',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  height: 1.0,
                                  color: amountAccent,
                                ),
                              ),
                              const UiSpace.horizontal(space: Space.s4),
                              UiText.t4(
                                text: formatAmount(entry.amount),
                                color: amountAccent,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // ── Unified Footer Actions: Settle | Items | Edit | Delete ──
                  if (hasFooterActions) ...[
                    const UiSpace.vertical(space: Space.s8),
                    UiDivider.horizontal(color: BorderColor.divider),
                    const UiSpace.vertical(space: Space.s6),
                    Row(
                      children: [
                        if (!readOnly && onSettleItem != null) ...[
                          Expanded(
                            child: _CardActionButton(
                              label: AppStrings.personSettleItemAction,
                              icon: Icons.task_alt_rounded,
                              bgColor:
                                  entry.type == PersonEntryType.debtIncrease
                                      ? BgColor.primary
                                      : BgColor.success,
                              fgColor:
                                  entry.type == PersonEntryType.debtIncrease
                                      ? ContentColor.onPrimary
                                      : ContentColor.onSuccess,
                              onPressed: onSettleItem,
                            ),
                          ),
                          if (entry.hasItems) ...[
                            const UiSpace.horizontal(space: Space.s6),
                            _CardItemsPillButton(
                              count: entry.items.length,
                              onPressed: () => _showItemsBottomSheet(context),
                            ),
                          ],
                          if (onEdit != null) ...[
                            const UiSpace.horizontal(space: Space.s6),
                            _CardIconActionButton(
                              tooltip: AppStrings.edit,
                              icon: Icons.edit_outlined,
                              iconColor: IconColor.second,
                              bgColor: BgColor.third,
                              onPressed: onEdit,
                            ),
                          ],
                          if (onDelete != null) ...[
                            const UiSpace.horizontal(space: Space.s6),
                            _CardIconActionButton(
                              tooltip: AppStrings.delete,
                              icon: Icons.delete_outline_rounded,
                              iconColor: IconColor.danger,
                              bgColor:
                                  BgColor.dangerLight.withValues(alpha: 0.65),
                              onPressed: onDelete,
                            ),
                          ],
                        ] else ...[
                          if (entry.hasItems) ...[
                            Expanded(
                              child: _CardActionButton(
                                label:
                                    'ریز اقلام (${JalaliDateUtils.toPersianDigits('${entry.items.length}')})',
                                icon: Icons.receipt_long_outlined,
                                bgColor: BgColor.primaryLight,
                                fgColor: ContentColor.primary,
                                onPressed: () => _showItemsBottomSheet(context),
                              ),
                            ),
                            if (!readOnly &&
                                (onEdit != null || onDelete != null))
                              const UiSpace.horizontal(space: Space.s6),
                          ],
                          if (!readOnly && onEdit != null)
                            Expanded(
                              child: _CardActionButton(
                                label: AppStrings.edit,
                                icon: Icons.edit_outlined,
                                bgColor: BgColor.third,
                                fgColor: ContentColor.first,
                                onPressed: onEdit,
                              ),
                            ),
                          if (!readOnly && onEdit != null && onDelete != null)
                            const UiSpace.horizontal(space: Space.s6),
                          if (!readOnly && onDelete != null)
                            entry.hasItems
                                ? _CardIconActionButton(
                                    tooltip: AppStrings.delete,
                                    icon: Icons.delete_outline_rounded,
                                    iconColor: IconColor.danger,
                                    bgColor: BgColor.dangerLight
                                        .withValues(alpha: 0.65),
                                    onPressed: onDelete,
                                  )
                                : Expanded(
                                    child: _CardActionButton(
                                      label: AppStrings.delete,
                                      icon: Icons.delete_outline_rounded,
                                      bgColor: BgColor.dangerLight
                                          .withValues(alpha: 0.65),
                                      fgColor: ContentColor.danger,
                                      onPressed: onDelete,
                                    ),
                                  ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlainMetaItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _PlainMetaItem({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const UiSpace.horizontal(space: Space.s2),
        Flexible(
          child: UiText.tiny(
            text: text,
            color: color,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _CardItemsPillButton extends StatelessWidget {
  final int count;
  final VoidCallback onPressed;

  const _CardItemsPillButton({
    required this.count,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'ریز اقلام',
      child: Material(
        color: BgColor.primaryLight,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            height: 34,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 15,
                  color: IconColor.primary,
                ),
                const UiSpace.horizontal(space: Space.s4),
                UiText.caption(
                  text: JalaliDateUtils.toPersianDigits('$count'),
                  color: ContentColor.primary,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final double height;
  final VoidCallback? onPressed;

  const _CardActionButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    this.height = 34,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: height,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fgColor),
                const UiSpace.horizontal(space: Space.s4),
                UiText.caption(
                  text: label,
                  color: fgColor,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardIconActionButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final VoidCallback? onPressed;

  const _CardIconActionButton({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 16, color: iconColor),
          ),
        ),
      ),
    );
  }
}
