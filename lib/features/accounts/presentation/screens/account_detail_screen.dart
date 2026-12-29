import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/presentation/controllers/account_detail_controller.dart';
import 'package:paapp/features/accounts/presentation/widgets/account_activity_card_widget.dart';
import 'package:paapp/features/accounts/presentation/widgets/account_form_sheet_widget.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class AccountDetailScreen extends GetView<AccountDetailController> {
  const AccountDetailScreen({super.key});

  Future<void> _openEditSheet(BuildContext context) async {
    final current = controller.account.value;
    if (current == null) return;
    final payload = await showAccountFormSheet(
      context: context,
      initialAccount: current,
    );
    if (payload == null) return;

    final res = await controller.updateCurrentAccount(
      name: payload.name,
      cardNumber: payload.cardNumber,
      accountIdentifier: payload.accountIdentifier,
      updateAccountIdentifier: true,
      bankKey: payload.bankKey,
      updateBankKey: true,
      colorHex: payload.colorHex,
      balance: payload.balance,
      includeInTotal: payload.includeInTotal,
      syncFromSms: payload.syncFromSms,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.accountUpdatedSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (controller.account.value == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.deleteAccountTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: AppStrings.deleteAccountConfirm,
          color: ContentColor.second,
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: UiOutlinedButton(
                  size: UiSize.medium,
                  fitContent: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: UiText.t4(
                    text: AppStrings.cancel,
                    color: ContentColor.primary,
                    maxLines: 1,
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiFilledButton(
                  size: UiSize.medium,
                  fitContent: true,
                  backgroundColor: BgColor.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    final res = await controller.deleteCurrentAccount();
                    switch (res) {
                      case Success():
                        Get.back(result: true);
                        UiSnackBar.showSuccess(
                          AppStrings.accountDeletedSuccess,
                          delay: 180,
                        );
                      case Err(:final failure):
                        UiSnackBar.showFailure(failure.message, delay: 180);
                    }
                  },
                  child: UiText.t4(
                    text: AppStrings.delete,
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: AppStrings.accountDetailTitle,
          actions: [
            IconButton(
              onPressed: () => _openEditSheet(context),
              tooltip: AppStrings.edit,
              icon: Icon(Icons.edit_outlined, color: IconColor.first),
            ),
            IconButton(
              onPressed: () => _confirmDelete(context),
              tooltip: AppStrings.delete,
              icon: Icon(Icons.delete_outline, color: IconColor.danger),
            ),
          ],
        ),
        body: UiContentArea(
          hasScroll: true,
          child: Obx(() {
            if (controller.isLoading.value && controller.report.value == null) {
              return Center(child: UiLoading.medium());
            }
            final error = controller.errorMessage.value;
            if (error != null && controller.report.value == null) {
              return Center(
                child: UiMessageBox.ghost(
                  type: MessageBoxType.error,
                  title: AppStrings.unexpectedError,
                  content: error,
                ),
              );
            }
            final report = controller.report.value;
            if (report == null) {
              return const EmptyStateWidget(
                message: AppStrings.accountNotFoundError,
              );
            }

            return RefreshIndicator(
              onRefresh: controller.loadReport,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
                children: [
                  _AccountHeaderCardWidget(account: report.account),
                  const UiSpace.vertical(space: Space.s12),
                  _MonthlyReportSummaryCardWidget(report: report),
                  if (!report.hasSmsPermission) ...[
                    const UiSpace.vertical(space: Space.s12),
                    UiMessageBox.ghost(
                      type: MessageBoxType.warning,
                      title: AppStrings.smsSyncPermissionDeniedTitle,
                      content: AppStrings.noSmsPermissionMonthlyHint,
                    ),
                  ],
                  const UiSpace.vertical(space: Space.s16),
                  UiText.t3(
                    text: AppStrings.monthlyReportTitle,
                    color: ContentColor.first,
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  _ActivityFilterRowWidget(
                    selectedFilter: controller.selectedFilter.value,
                    onSelected: controller.selectFilter,
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  if (controller.filteredActivities.isEmpty)
                    const EmptyStateWidget(
                      message: AppStrings.noMonthlyActivityEmpty,
                    )
                  else
                    ...controller.filteredActivities.map(
                      (activity) => Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 8),
                        child: AccountActivityCardWidget(activity: activity),
                      ),
                    ),
                  const UiSpace.vertical(space: Space.s24),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _AccountHeaderCardWidget extends StatelessWidget {
  final AccountEntity account;

  const _AccountHeaderCardWidget({required this.account});

  @override
  Widget build(BuildContext context) {
    final identifierText = account.cardNumber ??
        (account.accountIdentifier != null
            ? 'حساب: ${CurrencyFormatter.toPersianDigits(account.accountIdentifier!)}'
            : null);

    return UiCard.large(
      color: BgColor.primaryLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiText.t2(
            text: account.name,
            color: ContentColor.first,
            maxLines: 2,
            textOverflow: TextOverflow.ellipsis,
          ),
          if (identifierText != null) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.caption(
              text: identifierText,
              color: ContentColor.second,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ],
          if (account.isInactiveSmsAccount() || !account.includeInTotal) ...[
            const UiSpace.vertical(space: Space.s8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (account.isInactiveSmsAccount())
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: BgColor.warningLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: UiText.caption(
                      text: AppStrings.accountInactiveBadge,
                      color: ContentColor.warning,
                    ),
                  ),
                if (!account.includeInTotal)
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: BgColor.second,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: UiText.caption(
                      text: 'خارج از جمع کل',
                      color: ContentColor.second,
                    ),
                  ),
              ],
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          UiText.caption(
            text: 'موجودی فعلی',
            color: ContentColor.second,
          ),
          const UiSpace.vertical(space: Space.s2),
          UiText.t2(
            text: CurrencyFormatter.format(account.currentBalance),
            color: ContentColor.primary,
          ),
        ],
      ),
    );
  }
}

class _MonthlyReportSummaryCardWidget extends StatelessWidget {
  final AccountMonthlyReportEntity report;

  const _MonthlyReportSummaryCardWidget({required this.report});

  @override
  Widget build(BuildContext context) {
    final net = report.netChangeToman;
    final netFormatted = net < 0
        ? '- ${CurrencyFormatter.format(net.abs())}'
        : net > 0
            ? '+ ${CurrencyFormatter.format(net)}'
            : CurrencyFormatter.format(0);
    final netColor = net > 0
        ? ContentColor.success
        : net < 0
            ? ContentColor.danger
            : ContentColor.first;

    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _ReportMetricColumn(
                  label:
                      '${AppStrings.totalDepositsLabel} (${JalaliDateUtils.toPersianDigits('${report.depositCount}')})',
                  value: CurrencyFormatter.format(report.totalDepositsToman),
                  valueColor: ContentColor.success,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: _ReportMetricColumn(
                  label:
                      '${AppStrings.totalWithdrawalsLabel} (${JalaliDateUtils.toPersianDigits('${report.withdrawalCount}')})',
                  value:
                      CurrencyFormatter.format(report.totalWithdrawalsToman),
                  valueColor: ContentColor.danger,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s12),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: BgColor.first,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: UiText.caption(
                    text: AppStrings.netChangeLabel,
                    color: ContentColor.second,
                  ),
                ),
                Flexible(
                  child: UiText.t4(
                    text: netFormatted,
                    color: netColor,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportMetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _ReportMetricColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UiText.caption(
          text: label,
          color: ContentColor.second,
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
        const UiSpace.vertical(space: Space.s4),
        UiText.t4(
          text: value,
          color: valueColor,
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ActivityFilterRowWidget extends StatelessWidget {
  final AccountActivityFilter selectedFilter;
  final ValueChanged<AccountActivityFilter> onSelected;

  const _ActivityFilterRowWidget({
    required this.selectedFilter,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AccountActivityFilter.values.length,
        separatorBuilder: (_, _) => const UiSpace.horizontal(space: Space.s6),
        itemBuilder: (_, index) {
          final filter = AccountActivityFilter.values[index];
          final isSelected = selectedFilter == filter;
          return ChoiceChip(
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            label: UiText.caption(
              text: filter.label,
              color: isSelected ? ContentColor.onPrimary : ContentColor.first,
            ),
            selected: isSelected,
            selectedColor: BgColor.primary,
            backgroundColor: BgColor.second,
            side: BorderSide(
              color: isSelected ? BorderColor.primary : BorderColor.first,
            ),
            onSelected: (_) => onSelected(filter),
          );
        },
      ),
    );
  }
}
