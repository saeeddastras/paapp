import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_transaction_activity_entity.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class AccountActivityCardWidget extends StatelessWidget {
  final AccountTransactionActivityEntity activity;

  const AccountActivityCardWidget({
    super.key,
    required this.activity,
  });

  String _formatDateAndTime(int epochMillis) {
    final datePart = JalaliDateUtils.formatEpoch(epochMillis);
    final dt = DateTime.fromMillisecondsSinceEpoch(
      epochMillis,
      isUtc: true,
    ).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final timePart = JalaliDateUtils.toPersianDigits('$hh:$mm');
    return '$datePart • $timePart';
  }

  @override
  Widget build(BuildContext context) {
    final isDeposit = activity.isDeposit;
    final accentColor = isDeposit ? ContentColor.success : ContentColor.danger;
    final badgeBgColor =
        isDeposit ? BgColor.successLight : BgColor.dangerLight;
    final signPrefix = isDeposit ? '+' : '-';
    final sourceLabel = activity.source == AccountActivitySource.sms
        ? AppStrings.smsActivitySourceLabel
        : AppStrings.appActivitySourceLabel;

    return UiCard.medium(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: badgeBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isDeposit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: accentColor,
              size: 20,
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: activity.title,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                if (activity.note != null &&
                    activity.note!.trim().isNotEmpty) ...[
                  const UiSpace.vertical(space: Space.s2),
                  UiText.caption(
                    text: activity.note!.trim(),
                    color: ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
                const UiSpace.vertical(space: Space.s4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    UiText.caption(
                      text: _formatDateAndTime(activity.occurredAtEpoch),
                      color: ContentColor.second,
                    ),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: BgColor.third,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: UiText.caption(
                        text: sourceLabel,
                        color: ContentColor.second,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                UiText.t4(
                  text: '$signPrefix ${CurrencyFormatter.format(activity.amountToman)}',
                  color: accentColor,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                if (activity.balanceAfterToman != null) ...[
                  const UiSpace.vertical(space: Space.s4),
                  UiText.caption(
                    text:
                        'مانده: ${CurrencyFormatter.format(activity.balanceAfterToman!)}',
                    color: ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
