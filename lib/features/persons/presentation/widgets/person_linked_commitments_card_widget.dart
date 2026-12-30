import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_divider.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class PersonLinkedCommitmentsCardWidget extends StatelessWidget {
  final PersonDetailEntity detail;
  final String Function(int amount) formatAmount;
  final ValueChanged<int> onOpenPlan;
  final ValueChanged<int> onOpenBill;
  final VoidCallback onOpenCheques;

  const PersonLinkedCommitmentsCardWidget({
    super.key,
    required this.detail,
    required this.formatAmount,
    required this.onOpenPlan,
    required this.onOpenBill,
    required this.onOpenCheques,
  });

  @override
  Widget build(BuildContext context) {
    if (!detail.hasLinkedCommitments) {
      return const SizedBox.shrink();
    }

    return UiCard.medium(
      color: BgColor.second,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: BgColor.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.link_rounded,
                  size: 18,
                  color: IconColor.primary,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t5(
                      text: AppStrings.personLinkedCommitmentsTitle,
                      color: ContentColor.first,
                    ),
                    const UiSpace.vertical(space: Space.s2),
                    UiText.tiny(
                      text: AppStrings.personLinkedCommitmentsHint,
                      color: ContentColor.second,
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (detail.linkedPlans.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s10),
            UiDivider.horizontal(color: BorderColor.divider),
            const UiSpace.vertical(space: Space.s6),
            for (final plan in detail.linkedPlans)
              _CommitmentRow(
                icon: Icons.credit_score_outlined,
                iconBg: BgColor.infoLight,
                iconColor: IconColor.info,
                title: plan.title,
                subtitle: plan.isCancelled
                    ? 'لغوشده'
                    : plan.isCompleted
                        ? 'تسویه‌شده'
                        : '${JalaliDateUtils.toPersianDigits('${plan.unpaidCount}')} قسط باقی‌مانده • مانده: ${formatAmount(plan.remainingAmount)}',
                onTap: () => onOpenPlan(plan.planId),
              ),
          ],
          if (detail.linkedBills.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s6),
            UiDivider.horizontal(color: BorderColor.divider),
            const UiSpace.vertical(space: Space.s6),
            for (final bill in detail.linkedBills)
              _CommitmentRow(
                icon: Icons.receipt_long_outlined,
                iconBg: BgColor.primaryLight,
                iconColor: IconColor.primary,
                title: bill.title,
                subtitle:
                    '${bill.billingCycle.label} • ${formatAmount(bill.defaultAmount)} • ${JalaliDateUtils.toPersianDigits('${bill.paidCount}')} دوره پرداخت‌شده',
                onTap: () => onOpenBill(bill.billId),
              ),
          ],
          if (detail.linkedCheques.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s6),
            UiDivider.horizontal(color: BorderColor.divider),
            const UiSpace.vertical(space: Space.s6),
            for (final cheque in detail.linkedCheques)
              _CommitmentRow(
                icon: Icons.confirmation_number_outlined,
                iconBg: BgColor.warningLight,
                iconColor: IconColor.warning,
                title: '${cheque.type.label} • ${cheque.bankName}',
                subtitle:
                    '${cheque.status.label} • سررسید ${JalaliDateUtils.formatEpoch(cheque.dueDate)} • ${formatAmount(cheque.amount)}',
                onTap: onOpenCheques,
              ),
          ],
        ],
      ),
    );
  }
}

class _CommitmentRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CommitmentRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 4,
          vertical: 6,
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const UiSpace.horizontal(space: Space.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiText.t6(
                    text: title,
                    color: ContentColor.first,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                  const UiSpace.vertical(space: Space.s2),
                  UiText.tiny(
                    text: subtitle,
                    color: ContentColor.second,
                    maxLines: 2,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const UiSpace.horizontal(space: Space.s4),
            Icon(
              Icons.chevron_left_rounded,
              size: 18,
              color: IconColor.third,
            ),
          ],
        ),
      ),
    );
  }
}
