import 'package:flutter/material.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class InstallmentCardWidget extends StatelessWidget {
  final InstallmentPlanEntity plan;

  const InstallmentCardWidget({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return UiCard.medium(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: plan.title,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s4),
                UiText.caption(
                  text:
                      '${JalaliDateUtils.toPersianDigits(plan.totalCount.toString())} قسط',
                  color: ContentColor.second,
                ),
              ],
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Flexible(
            child: UiText.t4(
              text: CurrencyFormatter.format(plan.totalAmount),
              color: ContentColor.primary,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
