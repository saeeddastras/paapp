import 'dart:io';

import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_divider.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class PersonEntryCardWidget extends StatelessWidget {
  final PersonEntryEntity entry;
  final String Function(int amount) formatAmount;
  final ImageStorageService? imageStorageService;
  final bool readOnly;
  final bool itemsExpanded;
  final VoidCallback? onToggleItems;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const PersonEntryCardWidget({
    super.key,
    required this.entry,
    required this.formatAmount,
    this.imageStorageService,
    this.readOnly = false,
    this.itemsExpanded = true,
    this.onToggleItems,
    this.onEdit,
    this.onDelete,
  });

  Color _typeColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease ||
      PersonEntryType.paymentMade =>
        ContentColor.success,
      PersonEntryType.debtIncrease ||
      PersonEntryType.paymentReceived =>
        ContentColor.danger,
    };
  }

  Color _typeBg(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease ||
      PersonEntryType.paymentMade =>
        BgColor.successLight,
      PersonEntryType.debtIncrease ||
      PersonEntryType.paymentReceived =>
        BgColor.dangerLight,
    };
  }

  IconData _typeIcon(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.debtIncrease => Icons.arrow_downward_rounded,
      PersonEntryType.creditIncrease => Icons.arrow_upward_rounded,
      PersonEntryType.paymentMade => Icons.outbound_outlined,
      PersonEntryType.paymentReceived => Icons.move_to_inbox_outlined,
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

  @override
  Widget build(BuildContext context) {
    final today = JalaliDateUtils.todayJalali();
    final isPositive = entry.signedAmount >= 0;
    final accent = _typeColor(entry.type);
    final accentBg = _typeBg(entry.type);
    final isOverdue = entry.isOverdueAt(today);
    final isDueToday = entry.isDueTodayAt(today);

    return UiCard.medium(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accentBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(_typeIcon(entry.type), size: 18, color: accent),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.t4(
                        text: entry.title,
                        color: ContentColor.first,
                        maxLines: 2,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const UiSpace.vertical(space: Space.s4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accentBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: UiText.tiny(
                              text: entry.type.label,
                              color: accent,
                            ),
                          ),
                          UiText.caption(
                            text: JalaliDateUtils.formatEpoch(entry.entryDate),
                            color: ContentColor.second,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!readOnly && (onEdit != null || onDelete != null))
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: IconColor.second,
                    ),
                    onSelected: (value) {
                      if (value == 'edit') onEdit?.call();
                      if (value == 'delete') onDelete?.call();
                    },
                    itemBuilder: (_) => [
                      if (onEdit != null)
                        PopupMenuItem<String>(
                          value: 'edit',
                          child: UiText.t6(
                            text: AppStrings.edit,
                            color: ContentColor.first,
                          ),
                        ),
                      if (onDelete != null)
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: UiText.t6(
                            text: AppStrings.delete,
                            color: ContentColor.danger,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const UiSpace.vertical(space: Space.s8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: UiText.t4(
                  text:
                      '${isPositive ? '+' : '-'} ${formatAmount(entry.amount)}',
                  color: accent,
                ),
              ),
            ),
            if (entry.dueDate != null ||
                entry.linkedAccountTxId != null ||
                (entry.trackingCode != null &&
                    entry.trackingCode!.isNotEmpty)) ...[
              const UiSpace.vertical(space: Space.s8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (entry.dueDate != null)
                    _MetaChip(
                      icon: Icons.event_available_outlined,
                      text: isOverdue
                          ? 'وعده معوق: ${JalaliDateUtils.formatEpoch(entry.dueDate!)}'
                          : isDueToday
                              ? 'موعد تسویه امروز'
                              : 'وعده: ${JalaliDateUtils.formatEpoch(entry.dueDate!)}',
                      color: isOverdue
                          ? ContentColor.danger
                          : isDueToday
                              ? ContentColor.warning
                              : ContentColor.info,
                      bgColor: isOverdue
                          ? BgColor.dangerLight
                          : isDueToday
                              ? BgColor.warningLight
                              : BgColor.infoLight,
                    ),
                  if (entry.linkedAccountTxId != null)
                    _MetaChip(
                      icon: Icons.account_balance_wallet_outlined,
                      text: 'متصل به حساب بانکی',
                      color: ContentColor.primary,
                      bgColor: BgColor.primaryLight,
                    ),
                  if (entry.trackingCode != null &&
                      entry.trackingCode!.isNotEmpty)
                    _MetaChip(
                      icon: Icons.tag_rounded,
                      text:
                          'پیگیری: ${JalaliDateUtils.toPersianDigits(entry.trackingCode!)}',
                      color: ContentColor.second,
                      bgColor: BgColor.third,
                    ),
                ],
              ),
            ],
            if (entry.hasItems) ...[
              const UiSpace.vertical(space: Space.s8),
              InkWell(
                onTap: onToggleItems,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        itemsExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: IconColor.primary,
                      ),
                      const UiSpace.horizontal(space: Space.s4),
                      Expanded(
                        child: UiText.caption(
                          text:
                              'ریز اقلام (${JalaliDateUtils.toPersianDigits('${entry.items.length}')} مورد)',
                          color: ContentColor.primary,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (itemsExpanded) ...[
                const UiSpace.vertical(space: Space.s4),
                Container(
                  padding: const EdgeInsetsDirectional.all(8),
                  decoration: BoxDecoration(
                    color: BgColor.third,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < entry.items.length; i++) ...[
                        if (i > 0)
                          Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              vertical: 4,
                            ),
                            child: UiDivider.horizontal(
                              color: BorderColor.divider,
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: UiText.caption(
                                text: entry.items[i].itemTitle,
                                color: ContentColor.first,
                                maxLines: 2,
                              ),
                            ),
                            const UiSpace.horizontal(space: Space.s8),
                            Flexible(
                              flex: 2,
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: UiText.caption(
                                    text: formatAmount(
                                      entry.items[i].itemAmount,
                                    ),
                                    color: ContentColor.second,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
            if (entry.note != null && entry.note!.trim().isNotEmpty) ...[
              const UiSpace.vertical(space: Space.s6),
              UiText.caption(
                text: entry.note!.trim(),
                color: ContentColor.second,
                maxLines: 4,
              ),
            ],
            if (entry.receiptPath != null &&
                entry.receiptPath!.isNotEmpty &&
                imageStorageService != null) ...[
              const UiSpace.vertical(space: Space.s8),
              FutureBuilder<File?>(
                future: imageStorageService!.resolveReceiptFile(
                  entry.receiptPath,
                ),
                builder: (context, snapshot) {
                  final file = snapshot.data;
                  if (file == null) return const SizedBox.shrink();
                  return InkWell(
                    onTap: () => _showReceiptDialog(context, file),
                    borderRadius: BorderRadius.circular(10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        alignment: AlignmentDirectional.bottomEnd,
                        children: [
                          Image.file(
                            file,
                            height: 92,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            margin: const EdgeInsetsDirectional.all(6),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: UiText.tiny(
                              text: 'مشاهده رسید',
                              color: ContentColor.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final Color bgColor;

  const _MetaChip({
    required this.icon,
    required this.text,
    required this.color,
    required this.bgColor,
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
          Icon(icon, size: 13, color: color),
          const UiSpace.horizontal(space: Space.s4),
          Flexible(
            child: UiText.tiny(
              text: text,
              color: color,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
