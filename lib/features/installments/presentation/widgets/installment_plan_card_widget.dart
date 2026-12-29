import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/presentation/utils/installment_category_ui.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class InstallmentPlanCardWidget extends StatelessWidget {
  final InstallmentPlanSummaryEntity summary;
  final VoidCallback onTap;

  const InstallmentPlanCardWidget({
    super.key,
    required this.summary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final plan = summary.plan;
    final today = JalaliDateUtils.todayJalali();
    final overdueCount = summary.overdueCountAt(today);
    final maxOverdueDays = summary.maxOverdueDaysAt(today);
    final nextOpen = summary.nextOpenInstallment;
    final paidCountText = JalaliDateUtils.toPersianDigits(
      '${summary.paidCount} از ${summary.totalCount}',
    );

    final catBg = plan.isCancelled
        ? BgColor.third
        : InstallmentCategoryUi.bgColor(plan.category);
    final catIconColor = plan.isCancelled
        ? IconColor.second
        : InstallmentCategoryUi.iconColor(plan.category);
    final catIcon = InstallmentCategoryUi.iconFor(
      category: plan.category,
      subType: plan.subType,
    );

    final subLabel = plan.subType?.label ?? plan.category.label;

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
                child: Icon(
                  catIcon,
                  color: catIconColor,
                  size: 21,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t4(
                      text: plan.title,
                      color: plan.isCancelled
                          ? ContentColor.second
                          : ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    UiText.caption(
                      text: '${plan.providerName} • $subLabel',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (plan.isCancelled) ...[
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: _StatusPillWidget(
                    text: AppStrings.filterCancelled,
                    bgColor: BgColor.third,
                    textColor: ContentColor.second,
                  ),
                ),
              ] else if (summary.isAllSettled) ...[
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: _StatusPillWidget(
                    text: AppStrings.filterCompleted,
                    bgColor: BgColor.successLight,
                    textColor: ContentColor.success,
                  ),
                ),
              ] else if (overdueCount > 0) ...[
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: _StatusPillWidget(
                    text:
                        '${JalaliDateUtils.toPersianDigits(overdueCount.toString())} معوق (${JalaliDateUtils.toPersianDigits(maxOverdueDays.toString())} روز)',
                    bgColor: BgColor.dangerLight,
                    textColor: ContentColor.danger,
                  ),
                ),
              ],
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _MiniTagWidget(
                icon: InstallmentCategoryUi.paymentMethodIcon(plan.paymentMethod),
                text: plan.paymentMethod.label,
              ),
              if (plan.isChequeBased)
                _MiniTagWidget(
                  icon: Icons.confirmation_number_outlined,
                  text:
                      '${JalaliDateUtils.toPersianDigits('${summary.registeredSayadiCount}')} از ${JalaliDateUtils.toPersianDigits('${summary.totalCount}')} چک صیادی',
                ),
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          Row(
            children: [
              Expanded(
                child: UiText.caption(
                  text: 'پیشرفت: $paidCountText قسط',
                  color: ContentColor.second,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: UiText.t4(
                    text: plan.isCancelled
                        ? 'لغوشده'
                        : 'مانده: ${CurrencyFormatter.format(summary.totalRemaining)}',
                    color: plan.isCancelled
                        ? ContentColor.second
                        : summary.isAllSettled
                            ? ContentColor.success
                            : ContentColor.first,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: summary.progress,
              minHeight: 7,
              backgroundColor: BgColor.third,
              valueColor: AlwaysStoppedAnimation<Color>(
                plan.isCancelled
                    ? ContentColor.third
                    : summary.isAllSettled
                        ? ContentColor.success
                        : overdueCount > 0
                            ? ContentColor.danger
                            : InstallmentCategoryUi.iconColor(plan.category),
              ),
            ),
          ),
          if (nextOpen != null) ...[
            const UiSpace.vertical(space: Space.s8),
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: IconColor.second,
                ),
                const UiSpace.horizontal(space: Space.s4),
                Expanded(
                  child: UiText.caption(
                    text:
                        'سررسید بعدی: ${JalaliDateUtils.formatEpoch(nextOpen.dueDate)} (${CurrencyFormatter.format(nextOpen.remainingAmount)})',
                    color: ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPillWidget extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const _StatusPillWidget({
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: UiText.caption(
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
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 3,
      ),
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
