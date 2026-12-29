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
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.link_rounded,
                  size: 18,
                  color: IconColor.primary,
                ),
                const UiSpace.horizontal(space: Space.s6),
                Expanded(
                  child: UiText.t5(
                    text: AppStrings.personLinkedCommitmentsTitle,
                    color: ContentColor.first,
                  ),
                ),
              ],
            ),
            const UiSpace.vertical(space: Space.s4),
            UiText.tiny(
              text: AppStrings.personLinkedCommitmentsHint,
              color: ContentColor.second,
              maxLines: 3,
            ),
            if (detail.linkedPlans.isNotEmpty) ...[
              const UiSpace.vertical(space: Space.s8),
              UiDivider.horizontal(color: BorderColor.divider),
              const UiSpace.vertical(space: Space.s8),
              for (final plan in detail.linkedPlans)
                InkWell(
                  onTap: () => onOpenPlan(plan.planId),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.credit_score_outlined,
                          size: 18,
                          color: IconColor.info,
                        ),
                        const UiSpace.horizontal(space: Space.s8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiText.t6(
                                text: plan.title,
                                color: ContentColor.first,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                              UiText.tiny(
                                text: plan.isCancelled
                                    ? 'لغوشده'
                                    : plan.isCompleted
                                        ? 'تسویه‌شده'
                                        : '${JalaliDateUtils.toPersianDigits('${plan.unpaidCount}')} قسط باقی‌مانده • مانده: ${formatAmount(plan.remainingAmount)}',
                                color: ContentColor.second,
                                maxLines: 2,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: IconColor.third,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (detail.linkedBills.isNotEmpty) ...[
              const UiSpace.vertical(space: Space.s6),
              UiDivider.horizontal(color: BorderColor.divider),
              const UiSpace.vertical(space: Space.s6),
              for (final bill in detail.linkedBills)
                InkWell(
                  onTap: () => onOpenBill(bill.billId),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 18,
                          color: IconColor.primary,
                        ),
                        const UiSpace.horizontal(space: Space.s8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiText.t6(
                                text: bill.title,
                                color: ContentColor.first,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                              UiText.tiny(
                                text:
                                    '${bill.billingCycle.label} • ${formatAmount(bill.defaultAmount)} • ${JalaliDateUtils.toPersianDigits('${bill.paidCount}')} دوره پرداخت‌شده',
                                color: ContentColor.second,
                                maxLines: 2,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: IconColor.third,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (detail.linkedCheques.isNotEmpty) ...[
              const UiSpace.vertical(space: Space.s6),
              UiDivider.horizontal(color: BorderColor.divider),
              const UiSpace.vertical(space: Space.s6),
              for (final cheque in detail.linkedCheques)
                InkWell(
                  onTap: onOpenCheques,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.confirmation_number_outlined,
                          size: 18,
                          color: IconColor.warning,
                        ),
                        const UiSpace.horizontal(space: Space.s8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiText.t6(
                                text: '${cheque.type.label} • ${cheque.bankName}',
                                color: ContentColor.first,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                              UiText.tiny(
                                text:
                                    '${cheque.status.label} • سررسید ${JalaliDateUtils.formatEpoch(cheque.dueDate)} • ${formatAmount(cheque.amount)}',
                                color: ContentColor.second,
                                maxLines: 2,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: IconColor.third,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
