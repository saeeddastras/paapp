import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/presentation/utils/recurring_bill_ui.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class RecurringBillCardWidget extends StatelessWidget {
  final RecurringBillSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final VoidCallback onTap;
  final ValueChanged<BillOccurrenceEntity>? onQuickPay;
  final ValueChanged<BillOccurrenceEntity>? onQuickSkip;
  final VoidCallback? onToggleActive;

  const RecurringBillCardWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    required this.onTap,
    this.onQuickPay,
    this.onQuickSkip,
    this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    final bill = summary.bill;
    final today = JalaliDateUtils.todayJalali();
    final overdueCount = summary.overdueCountAt(today);
    final maxOverdueDays = summary.maxOverdueDaysAt(today);
    final isExpired = bill.isExpiredAt(today);
    final isRenewalDue = bill.isActive && bill.isRenewalDueAt(today);
    final nextPending = summary.nextPendingOccurrence;
    final currentOcc = summary.currentMonthOccurrenceAt(today);
    final targetOcc = nextPending ?? currentOcc;

    final catBg = !bill.isActive || isExpired
        ? BgColor.third
        : RecurringBillUi.bgColor(bill.billKind);
    final catIconColor = !bill.isActive || isExpired
        ? IconColor.second
        : RecurringBillUi.iconColor(bill.billKind);
    final catIcon = RecurringBillUi.iconFor(bill.billKind);

    final displayAmount = targetOcc != null
        ? (targetOcc.isPaid
            ? targetOcc.paidAmount
            : summary.effectiveAmountFor(targetOcc))
        : bill.defaultAmount;

    return UiCard.medium(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: catBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(catIcon, color: catIconColor, size: 21),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t4(
                      text: bill.title,
                      color: bill.isActive && !isExpired
                          ? ContentColor.first
                          : ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    UiText.caption(
                      text:
                          '${bill.billKind.label} • ${bill.billingCycle.label}',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s6),
              if (overdueCount > 0)
                Flexible(
                  child: _StatusBadgeWidget(
                    text:
                        '${JalaliDateUtils.toPersianDigits('$overdueCount')} معوق (${JalaliDateUtils.toPersianDigits('$maxOverdueDays')} روز)',
                    bgColor: BgColor.dangerLight,
                    textColor: ContentColor.danger,
                  ),
                )
              else if (isRenewalDue)
                Flexible(
                  child: _StatusBadgeWidget(
                    text: 'نزدیک تمدید',
                    bgColor: BgColor.warningLight,
                    textColor: ContentColor.warning,
                  ),
                )
              else if (isExpired)
                Flexible(
                  child: _StatusBadgeWidget(
                    text: 'منقضی',
                    bgColor: BgColor.third,
                    textColor: ContentColor.second,
                  ),
                )
              else if (!bill.isActive)
                Flexible(
                  child: _StatusBadgeWidget(
                    text: 'متوقف',
                    bgColor: BgColor.third,
                    textColor: ContentColor.second,
                  ),
                )
              else if (currentOcc != null && currentOcc.isPaid)
                Flexible(
                  child: _StatusBadgeWidget(
                    text: 'این ماه پرداخت شد',
                    bgColor: BgColor.successLight,
                    textColor: ContentColor.success,
                  ),
                )
              else if (currentOcc != null && currentOcc.isSkipped)
                Flexible(
                  child: _StatusBadgeWidget(
                    text: 'این ماه رد شد',
                    bgColor: BgColor.third,
                    textColor: ContentColor.second,
                  ),
                ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(Icons.more_vert_rounded, color: IconColor.second),
                onSelected: (action) {
                  switch (action) {
                    case 'detail':
                      onTap();
                    case 'skip':
                      if (nextPending != null) {
                        onQuickSkip?.call(nextPending);
                      }
                    case 'toggle':
                      onToggleActive?.call();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem<String>(
                    value: 'detail',
                    child: Text('مشاهده جزئیات و دوره‌ها'),
                  ),
                  if (nextPending != null)
                    const PopupMenuItem<String>(
                      value: 'skip',
                      child: Text(AppStrings.billSkipAction),
                    ),
                  PopupMenuItem<String>(
                    value: 'toggle',
                    child: Text(
                      bill.isActive
                          ? 'توقف موقت تولید دوره'
                          : 'فعال‌سازی مجدد',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _MiniTagWidget(
                icon: RecurringBillUi.paymentMethodIcon(bill.paymentMethod),
                text: bill.paymentMethod.label,
              ),
              if (bill.isVariableAmount)
                const _MiniTagWidget(
                  icon: Icons.tune_rounded,
                  text: 'مبلغ متغیر',
                ),
              if (bill.hasCustomActiveMonths)
                _MiniTagWidget(
                  icon: Icons.calendar_month_outlined,
                  text:
                      '${JalaliDateUtils.toPersianDigits('${bill.activeMonthsList.length}')} ماه فعال',
                ),
              if (bill.billIdentifier != null &&
                  bill.billIdentifier!.isNotEmpty)
                _MiniTagWidget(
                  icon: Icons.tag_rounded,
                  text: bill.billIdentifier!,
                ),
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.caption(
                      text: nextPending != null
                          ? 'سررسید ${RecurringBillUi.formatPeriodKey(nextPending.periodKey)}: ${JalaliDateUtils.formatEpoch(nextPending.dueDate)}'
                          : 'روز ${JalaliDateUtils.toPersianDigits('${bill.dueDayOfMonth}')} هر دوره',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: UiText.t4(
                        text: displayAmount > 0
                            ? formatAmount(displayAmount)
                            : 'مبلغ متغیر (ثبت نشده)',
                        color: targetOcc != null && targetOcc.isPaid
                            ? ContentColor.success
                            : ContentColor.first,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
              if (nextPending != null && onQuickPay != null) ...[
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: UiFilledButton(
                    size: UiSize.small,
                    fitContent: true,
                    onPressed: () => onQuickPay!(nextPending),
                    child: UiText.caption(
                      text: AppStrings.billPayAction,
                      color: ContentColor.onPrimary,
                      maxLines: 1,
                    ),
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

class _StatusBadgeWidget extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const _StatusBadgeWidget({
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: UiText.tiny(
        text: text,
        color: textColor,
        maxLines: 1,
        textOverflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _MiniTagWidget extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniTagWidget({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: BgColor.third,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: IconColor.second),
          const SizedBox(width: 4),
          Flexible(
            child: UiText.tiny(
              text: text,
              color: ContentColor.second,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
