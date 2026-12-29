import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/presentation/controllers/sms_startup_sync_controller.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class SmsStartupSyncScreen extends GetView<SmsStartupSyncController> {
  const SmsStartupSyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        body: SafeArea(
          child: UiContentArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: UiCard.large(
                  child: Obx(() {
                    final progress = controller.progressState.value;
                    final denied = controller.isPermissionDenied.value;
                    final error = controller.errorMessage.value;
                    final percentText =
                        '${CurrencyFormatter.toPersianDigits('${progress.percentage}')}٪';

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: BgColor.primary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              denied
                                  ? Icons.sms_failed_outlined
                                  : Icons.account_balance_wallet_outlined,
                              size: 32,
                              color: denied
                                  ? IconColor.danger
                                  : IconColor.primary,
                            ),
                          ),
                        ),
                        const UiSpace.vertical(space: Space.s16),
                        UiText.t2(
                          text: AppStrings.smsSyncTitle,
                          color: ContentColor.first,
                          textAlign: TextAlign.center,
                        ),
                        const UiSpace.vertical(space: Space.s6),
                        UiText.subtitle(
                          text: AppStrings.smsSyncSubtitle,
                          color: ContentColor.second,
                          textAlign: TextAlign.center,
                        ),
                        const UiSpace.vertical(space: Space.s20),
                        if (denied) ...[
                          UiMessageBox.ghost(
                            type: MessageBoxType.warning,
                            title: AppStrings.smsSyncPermissionDeniedTitle,
                            content: AppStrings.smsSyncPermissionDeniedMessage,
                          ),
                          const UiSpace.vertical(space: Space.s16),
                          UiFilledButton(
                            expanded: true,
                            onPressed: () => controller.startSync(
                              requestPermissionIfNeeded: true,
                            ),
                            child: UiText.t4(
                              text: AppStrings.smsSyncRetryPermission,
                              color: ContentColor.onPrimary,
                            ),
                          ),
                          const UiSpace.vertical(space: Space.s8),
                          UiOutlinedButton(
                            expanded: true,
                            onPressed: controller.enterDashboard,
                            child: UiText.t4(
                              text: AppStrings.smsSyncContinueWithoutSms,
                              color: ContentColor.primary,
                            ),
                          ),
                        ] else if (error != null) ...[
                          UiMessageBox.ghost(
                            type: MessageBoxType.error,
                            title: AppStrings.unexpectedError,
                            content: error,
                          ),
                          const UiSpace.vertical(space: Space.s16),
                          UiFilledButton(
                            expanded: true,
                            onPressed: controller.enterDashboard,
                            child: UiText.t4(
                              text: AppStrings.smsSyncContinueWithoutSms,
                              color: ContentColor.onPrimary,
                            ),
                          ),
                        ] else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: UiText.t4(
                                  text: controller.stageLabel,
                                  color: ContentColor.first,
                                  maxLines: 1,
                                  textOverflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const UiSpace.horizontal(space: Space.s8),
                              UiText.t3(
                                text: percentText,
                                color: ContentColor.primary,
                              ),
                            ],
                          ),
                          const UiSpace.vertical(space: Space.s8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress.progress.clamp(0.0, 1.0),
                              minHeight: 10,
                              backgroundColor: BgColor.third,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                BgColor.primary,
                              ),
                            ),
                          ),
                          const UiSpace.vertical(space: Space.s12),
                          _ProgressStatsRowWidget(progress: progress),
                        ],
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressStatsRowWidget extends StatelessWidget {
  final SmsSyncProgressEntity progress;

  const _ProgressStatsRowWidget({required this.progress});

  @override
  Widget build(BuildContext context) {
    final scanned = CurrencyFormatter.toPersianDigits('${progress.scannedCount}');
    final total = CurrencyFormatter.toPersianDigits('${progress.totalCount}');
    final accounts = CurrencyFormatter.toPersianDigits(
      '${progress.discoveredAccountsCount}',
    );

    return Row(
      children: [
        Expanded(
          child: UiText.caption(
            text: progress.totalCount > 0
                ? '$scanned از $total پیامک بانکی'
                : 'آماده‌سازی...',
            color: ContentColor.second,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
        const UiSpace.horizontal(space: Space.s8),
        Flexible(
          child: UiText.caption(
            text: 'حساب‌های یافت‌شده: $accounts',
            color: ContentColor.primary,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
