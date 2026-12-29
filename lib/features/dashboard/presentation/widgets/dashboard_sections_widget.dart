import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class HeroSafeToSpendCardWidget extends StatelessWidget {
  final DashboardSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final bool isPrivacyMode;
  final VoidCallback onTogglePrivacy;

  const HeroSafeToSpendCardWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    required this.isPrivacyMode,
    required this.onTogglePrivacy,
  });

  @override
  Widget build(BuildContext context) {
    final isHealthy = summary.safeToSpend >= 0;
    final hasExtraBreakdown = summary.monthlyBillsCommitment > 0 ||
        summary.monthlyChequesCommitment > 0 ||
        summary.monthlyPersonsDebtCommitment > 0;
    final breakdownParts = <String>[
      'اقساط: ${formatAmount(summary.monthlyInstallmentsCommitment)}',
      if (summary.monthlyBillsCommitment > 0)
        'ثابت و قبوض: ${formatAmount(summary.monthlyBillsCommitment)}',
      if (summary.monthlyChequesCommitment > 0)
        'چک‌ها: ${formatAmount(summary.monthlyChequesCommitment)}',
      if (summary.monthlyPersonsDebtCommitment > 0)
        'اشخاص: ${formatAmount(summary.monthlyPersonsDebtCommitment)}',
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [BgColor.primary, BgColor.accent],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: BgColor.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -28,
            end: -24,
            child: IgnorePointer(
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isHealthy
                                ? Icons.verified_outlined
                                : Icons.warning_amber_rounded,
                            size: 14,
                            color: isHealthy
                                ? IconColor.onPrimary
                                : IconColor.danger,
                          ),
                          const UiSpace.horizontal(space: Space.s4),
                          UiText.caption(
                            text: isHealthy
                                ? AppStrings.healthyBalanceStatus
                                : AppStrings.deficitBalanceStatus,
                            color: isHealthy
                                ? ContentColor.onPrimary
                                : ContentColor.danger,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onTogglePrivacy,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(4),
                        child: Icon(
                          isPrivacyMode
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: IconColor.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const UiSpace.vertical(space: Space.s12),
                UiText.caption(
                  text: AppStrings.safeToSpend,
                  color: ContentColor.onPrimary.withValues(alpha: 0.85),
                ),
                const UiSpace.vertical(space: Space.s4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: UiText.h2(
                    text: formatAmount(summary.safeToSpend),
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                  ),
                ),
                const UiSpace.vertical(space: Space.s16),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _HeroBreakdownCell(
                              label: AppStrings.totalBalance,
                              value: formatAmount(summary.totalBalance),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color: ContentColor.onPrimary.withValues(alpha: 0.2),
                            margin: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                            ),
                          ),
                          Expanded(
                            child: _HeroBreakdownCell(
                              label: hasExtraBreakdown
                                  ? AppStrings.monthlyTotalCommitments
                                  : AppStrings.monthlyInstallmentsCommitment,
                              value: formatAmount(summary.monthlyObligations),
                            ),
                          ),
                        ],
                      ),
                      if (hasExtraBreakdown) ...[
                        const UiSpace.vertical(space: Space.s6),
                        UiText.tiny(
                          text: breakdownParts.join(' • '),
                          color: ContentColor.onPrimary.withValues(alpha: 0.85),
                          maxLines: 2,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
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

class _HeroBreakdownCell extends StatelessWidget {
  final String label;
  final String value;

  const _HeroBreakdownCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        UiText.caption(
          text: label,
          color: ContentColor.onPrimary.withValues(alpha: 0.8),
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
        const UiSpace.vertical(space: Space.s2),
        UiText.t5(
          text: value,
          color: ContentColor.onPrimary,
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class ChequeCoverageAlertBannerWidget extends StatelessWidget {
  final List<ChequeCoverageEntity> warnings;
  final String Function(int amount) formatAmount;
  final VoidCallback onTap;

  const ChequeCoverageAlertBannerWidget({
    super.key,
    required this.warnings,
    required this.formatAmount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    final first = warnings.first;
    final isUrgent = first.windowDays <= 7;
    return UiCard.medium(
      color: isUrgent ? BgColor.dangerLight : BgColor.warningLight,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (isUrgent ? BgColor.danger : BgColor.warning)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 20,
              color: isUrgent ? IconColor.danger : IconColor.warning,
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: AppStrings.chequeCoverageAlertTitle,
                  color: isUrgent ? ContentColor.danger : ContentColor.warning,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s2),
                ...warnings.take(2).map(
                      (w) => Padding(
                        padding: const EdgeInsetsDirectional.only(top: 2),
                        child: UiText.caption(
                          text:
                              'حساب «${w.accountName}» برای ${CurrencyFormatter.toPersianDigits('${w.chequeCount}')} چک در ${CurrencyFormatter.toPersianDigits('${w.windowDays}')} روز آینده ${formatAmount(w.deficitAmount)} کسری دارد.',
                          color: ContentColor.first,
                        ),
                      ),
                    ),
              ],
            ),
          ),
          const UiSpace.horizontal(space: Space.s4),
          Icon(
            Icons.chevron_left_rounded,
            size: 20,
            color: isUrgent ? IconColor.danger : IconColor.warning,
          ),
        ],
      ),
    );
  }
}

class OverdueAlertBannerWidget extends StatelessWidget {
  final int overdueInstallmentsCount;
  final int overdueBillsCount;
  final int overdueChequesCount;
  final String formattedAmount;
  final VoidCallback onTap;

  const OverdueAlertBannerWidget({
    super.key,
    required this.overdueInstallmentsCount,
    this.overdueBillsCount = 0,
    this.overdueChequesCount = 0,
    required this.formattedAmount,
    required this.onTap,
  });

  String _subtitleText() {
    final parts = <String>[];
    if (overdueInstallmentsCount > 0) {
      parts.add(
        '${CurrencyFormatter.toPersianDigits('$overdueInstallmentsCount')} قسط',
      );
    }
    if (overdueBillsCount > 0) {
      parts.add(
        '${CurrencyFormatter.toPersianDigits('$overdueBillsCount')} هزینه ثابت',
      );
    }
    if (overdueChequesCount > 0) {
      parts.add(
        '${CurrencyFormatter.toPersianDigits('$overdueChequesCount')} چک',
      );
    }
    final joined = parts.isEmpty ? 'معوقه' : '${parts.join(' و ')} معوق';
    return '$joined • $formattedAmount';
  }

  @override
  Widget build(BuildContext context) {
    return UiCard.medium(
      color: BgColor.dangerLight,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: BgColor.danger.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.notifications_active_outlined,
                  color: IconColor.danger,
                  size: 20,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t4(
                      text: AppStrings.overdueAlertTitle,
                      color: ContentColor.danger,
                      maxLines: 2,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const UiSpace.vertical(space: Space.s2),
                    UiText.caption(
                      text: _subtitleText(),
                      color: ContentColor.first,
                      maxLines: 2,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s6),
              Icon(
                Icons.chevron_left_rounded,
                color: IconColor.danger,
                size: 22,
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: BgColor.danger,
                borderRadius: BorderRadius.circular(10),
              ),
              child: UiText.caption(
                text: AppStrings.viewOverdueAction,
                color: ContentColor.onDanger,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuickActionsRowWidget extends StatelessWidget {
  final VoidCallback onAddInstallment;
  final VoidCallback? onSyncSms;
  final bool isSyncingSms;
  final VoidCallback onOpenAccounts;
  final VoidCallback onOpenPersons;

  const QuickActionsRowWidget({
    super.key,
    required this.onAddInstallment,
    required this.onSyncSms,
    required this.isSyncingSms,
    required this.onOpenAccounts,
    required this.onOpenPersons,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionItemWidget(
            icon: Icons.add_circle_outline_rounded,
            label: AppStrings.quickActionAddInstallment,
            iconColor: IconColor.primary,
            bgColor: BgColor.primaryLight,
            onTap: onAddInstallment,
          ),
        ),
        const UiSpace.horizontal(space: Space.s8),
        Expanded(
          child: _QuickActionItemWidget(
            icon: Icons.sync_rounded,
            label: AppStrings.quickActionSyncSms,
            iconColor: IconColor.accent,
            bgColor: BgColor.accentLight,
            isLoading: isSyncingSms,
            onTap: isSyncingSms ? null : onSyncSms,
          ),
        ),
        const UiSpace.horizontal(space: Space.s8),
        Expanded(
          child: _QuickActionItemWidget(
            icon: Icons.account_balance_wallet_outlined,
            label: AppStrings.quickActionAccounts,
            iconColor: IconColor.success,
            bgColor: BgColor.successLight,
            onTap: onOpenAccounts,
          ),
        ),
        const UiSpace.horizontal(space: Space.s8),
        Expanded(
          child: _QuickActionItemWidget(
            icon: Icons.people_outline_rounded,
            label: AppStrings.quickActionPersons,
            iconColor: IconColor.warning,
            bgColor: BgColor.warningLight,
            onTap: onOpenPersons,
          ),
        ),
      ],
    );
  }
}

class _QuickActionItemWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color bgColor;
  final VoidCallback? onTap;
  final bool isLoading;

  const _QuickActionItemWidget({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.bgColor,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return UiCard.small(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  )
                : Icon(icon, size: 20, color: iconColor),
          ),
          const UiSpace.vertical(space: Space.s6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: UiText.caption(
              text: label,
              color: ContentColor.first,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class OverviewMetricsGridWidget extends StatelessWidget {
  final DashboardSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final VoidCallback onTapAccounts;
  final VoidCallback onTapPersons;

  const OverviewMetricsGridWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    required this.onTapAccounts,
    required this.onTapPersons,
  });

  @override
  Widget build(BuildContext context) {
    final activeFa = CurrencyFormatter.toPersianDigits(
      '${summary.activeAccountsCount}',
    );
    final totalFa = CurrencyFormatter.toPersianDigits(
      '${summary.totalAccountsCount}',
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: UiCard.medium(
              onTap: onTapAccounts,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_outlined,
                        size: 18,
                        color: IconColor.primary,
                      ),
                      const UiSpace.horizontal(space: Space.s6),
                      Expanded(
                        child: UiText.caption(
                          text: AppStrings.accountsActiveSummary,
                          color: ContentColor.second,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  UiText.t3(
                    text: '$activeFa از $totalFa حساب',
                    color: ContentColor.first,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                  const UiSpace.vertical(space: Space.s4),
                  UiText.caption(
                    text: formatAmount(summary.totalBalance),
                    color: ContentColor.primary,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: UiCard.medium(
              onTap: onTapPersons,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 18,
                        color: IconColor.accent,
                      ),
                      const UiSpace.horizontal(space: Space.s6),
                      Expanded(
                        child: UiText.caption(
                          text: AppStrings.navPersons,
                          color: ContentColor.second,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  UiText.caption(
                    text:
                        '${AppStrings.personsReceivableLabel}: ${formatAmount(summary.totalReceivableFromPersons)}',
                    color: ContentColor.success,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                  const UiSpace.vertical(space: Space.s4),
                  UiText.caption(
                    text:
                        '${AppStrings.personsDebtLabel}: ${formatAmount(summary.totalDebtToPersons)}',
                    color: summary.totalDebtToPersons > 0
                        ? ContentColor.danger
                        : ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardReportsSectionWidget extends StatelessWidget {
  final DashboardSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final VoidCallback onTapInstallments;
  final VoidCallback onTapCheques;

  const DashboardReportsSectionWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    required this.onTapInstallments,
    required this.onTapCheques,
  });

  @override
  Widget build(BuildContext context) {
    final totalScheduled = summary.monthlyTotalScheduled;
    final progress = summary.monthlyProgressRatio;
    final progressPct = CurrencyFormatter.toPersianDigits(
      '${(progress * 100).round()}',
    );
    final next7CountFa = CurrencyFormatter.toPersianDigits(
      '${summary.next7DaysCommitmentsCount}',
    );
    final isNext7Tight = summary.next7DaysCommitmentsAmount > summary.totalBalance;

    final activePlansFa = CurrencyFormatter.toPersianDigits(
      '${summary.activePlansCount}',
    );
    final remainingCountFa = CurrencyFormatter.toPersianDigits(
      '${summary.totalRemainingInstallmentsCount}',
    );
    final issuedCountFa = CurrencyFormatter.toPersianDigits(
      '${summary.pendingIssuedChequesCount}',
    );
    final receivedCountFa = CurrencyFormatter.toPersianDigits(
      '${summary.pendingReceivedChequesCount}',
    );
    final bouncedCountFa = CurrencyFormatter.toPersianDigits(
      '${summary.bouncedChequesCount}',
    );
    final isNetPositive = summary.netFinancialPosition >= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiText.t3(
          text: AppStrings.dashboardReportsTitle,
          color: ContentColor.first,
        ),
        const UiSpace.vertical(space: Space.s8),
        // Card 1: Monthly Progress & 7-Day Cash Pressure
        UiCard.medium(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.donut_large_rounded,
                    size: 18,
                    color: IconColor.primary,
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  Expanded(
                    child: UiText.t4(
                      text: AppStrings.monthlyProgressTitle,
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: progress >= 1.0
                          ? BgColor.successLight
                          : BgColor.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: UiText.caption(
                      text: totalScheduled > 0 ? '$progressPct٪' : '۰٪',
                      color: progress >= 1.0
                          ? ContentColor.success
                          : ContentColor.primary,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
              const UiSpace.vertical(space: Space.s8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: BgColor.third,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progress >= 1.0 ? BgColor.success : BgColor.primary,
                  ),
                ),
              ),
              const UiSpace.vertical(space: Space.s8),
              Row(
                children: [
                  Expanded(
                    child: _ReportMetricCell(
                      label: 'پرداخت‌شده این ماه',
                      value: formatAmount(summary.monthlyPaidAmount),
                      valueColor: ContentColor.success,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s8),
                  Expanded(
                    child: _ReportMetricCell(
                      label: 'مانده تا پایان ماه',
                      value: formatAmount(summary.monthlyObligations),
                      valueColor: summary.monthlyObligations > 0
                          ? ContentColor.primary
                          : ContentColor.second,
                      crossAxisAlignment: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: 10),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: BorderColor.divider,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isNext7Tight
                          ? BgColor.dangerLight
                          : BgColor.warningLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.date_range_rounded,
                      size: 16,
                      color: isNext7Tight
                          ? IconColor.danger
                          : IconColor.warning,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiText.caption(
                          text: AppStrings.next7DaysTitle,
                          color: ContentColor.first,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                        UiText.tiny(
                          text: '$next7CountFa مورد در پیش رو',
                          color: ContentColor.second,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s8),
                  Flexible(
                    child: UiText.t4(
                      text: formatAmount(summary.next7DaysCommitmentsAmount),
                      color: isNext7Tight
                          ? ContentColor.danger
                          : ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const UiSpace.vertical(space: Space.s10),
        // Card 2: Debt & Cheques Portfolio Report
        UiCard.medium(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 18,
                    color: IconColor.accent,
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  Expanded(
                    child: UiText.t4(
                      text: AppStrings.debtPortfolioTitle,
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const UiSpace.vertical(space: Space.s10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: onTapInstallments,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsetsDirectional.all(10),
                          decoration: BoxDecoration(
                            color: BgColor.third,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              UiText.tiny(
                                text: AppStrings.totalRemainingDebtLabel,
                                color: ContentColor.second,
                                maxLines: 2,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                              const UiSpace.vertical(space: Space.s4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: UiText.t4(
                                  text: formatAmount(
                                    summary.totalRemainingInstallmentsDebt,
                                  ),
                                  color: ContentColor.first,
                                  maxLines: 1,
                                ),
                              ),
                              const UiSpace.vertical(space: Space.s2),
                              UiText.tiny(
                                text: '$activePlansFa طرح • $remainingCountFa قسط',
                                color: ContentColor.primary,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsetsDirectional.all(10),
                        decoration: BoxDecoration(
                          color: isNetPositive
                              ? BgColor.successLight
                              : BgColor.dangerLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            UiText.tiny(
                              text: AppStrings.netFinancialPositionLabel,
                              color: ContentColor.second,
                              maxLines: 2,
                              textOverflow: TextOverflow.ellipsis,
                            ),
                            const UiSpace.vertical(space: Space.s4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: UiText.t4(
                                text: formatAmount(summary.netFinancialPosition),
                                color: isNetPositive
                                    ? ContentColor.success
                                    : ContentColor.danger,
                                maxLines: 1,
                              ),
                            ),
                            const UiSpace.vertical(space: Space.s2),
                            UiText.tiny(
                              text: isNetPositive ? 'تراز مثبت' : 'تراز منفی',
                              color: isNetPositive
                                  ? ContentColor.success
                                  : ContentColor.danger,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (summary.categoryDebtBreakdown.isNotEmpty) ...[
                const UiSpace.vertical(space: Space.s10),
                ...summary.categoryDebtBreakdown.map((item) {
                  final total = summary.totalRemainingInstallmentsDebt;
                  final share = total <= 0
                      ? 0.0
                      : (item.remainingAmount / total).clamp(0.0, 1.0);
                  final countFa = CurrencyFormatter.toPersianDigits(
                    '${item.activePlanCount}',
                  );
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: UiText.caption(
                                text: '${item.category.label} ($countFa)',
                                color: ContentColor.second,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const UiSpace.horizontal(space: Space.s6),
                            Flexible(
                              child: UiText.caption(
                                text: formatAmount(item.remainingAmount),
                                color: ContentColor.first,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const UiSpace.vertical(space: Space.s4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: share,
                            minHeight: 5,
                            backgroundColor: BgColor.third,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              switch (item.category) {
                                InstallmentCategory.bankLoan => BgColor.primary,
                                InstallmentCategory.personalInstallment =>
                                  BgColor.accent,
                                InstallmentCategory.storeBnpl => BgColor.warning,
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: BorderColor.divider,
                ),
              ),
              InkWell(
                onTap: onTapCheques,
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    Expanded(
                      child: _ReportMetricCell(
                        label:
                            '${AppStrings.issuedChequesPendingLabel} ($issuedCountFa)',
                        value: formatAmount(summary.pendingIssuedChequesAmount),
                        valueColor: summary.pendingIssuedChequesAmount > 0
                            ? ContentColor.warning
                            : ContentColor.second,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Expanded(
                      child: _ReportMetricCell(
                        label:
                            '${AppStrings.receivedChequesPendingLabel} ($receivedCountFa)',
                        value: formatAmount(summary.pendingReceivedChequesAmount),
                        valueColor: summary.pendingReceivedChequesAmount > 0
                            ? ContentColor.success
                            : ContentColor.second,
                        crossAxisAlignment: CrossAxisAlignment.end,
                      ),
                    ),
                  ],
                ),
              ),
              if (summary.bouncedChequesCount > 0) ...[
                const UiSpace.vertical(space: Space.s6),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: BgColor.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: UiText.tiny(
                      text: '$bouncedCountFa چک برگشتی نیازمند پیگیری',
                      color: ContentColor.danger,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportMetricCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final CrossAxisAlignment crossAxisAlignment;

  const _ReportMetricCell({
    required this.label,
    required this.value,
    required this.valueColor,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        UiText.tiny(
          text: label,
          color: ContentColor.second,
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
        const UiSpace.vertical(space: Space.s2),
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

class _DashboardSectionHeaderWidget extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeTextColor;
  final VoidCallback onSeeAll;

  const _DashboardSectionHeaderWidget({
    required this.title,
    required this.icon,
    required this.iconColor,
    this.badgeText,
    this.badgeBg,
    this.badgeTextColor,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: iconColor),
            const UiSpace.horizontal(space: Space.s6),
            Expanded(
              child: UiText.t3(
                text: title,
                color: ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  UiText.caption(
                    text: AppStrings.seeAllAction,
                    color: ContentColor.primary,
                  ),
                  const UiSpace.horizontal(space: Space.s2),
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 16,
                    color: IconColor.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (badgeText != null) ...[
          const UiSpace.vertical(space: Space.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: badgeBg ?? BgColor.third,
                borderRadius: BorderRadius.circular(10),
              ),
              child: UiText.caption(
                text: badgeText!,
                color: badgeTextColor ?? ContentColor.second,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class OverdueInstallmentsSectionWidget extends StatelessWidget {
  final List<UpcomingInstallmentPreviewEntity> items;
  final int totalOverdueCount;
  final int totalOverdueAmount;
  final String Function(int amount) formatAmount;
  final VoidCallback onSeeAll;
  final ValueChanged<int> onTapPlan;

  const OverdueInstallmentsSectionWidget({
    super.key,
    required this.items,
    required this.totalOverdueCount,
    required this.totalOverdueAmount,
    required this.formatAmount,
    required this.onSeeAll,
    required this.onTapPlan,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final countFa = CurrencyFormatter.toPersianDigits('$totalOverdueCount');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashboardSectionHeaderWidget(
          title: AppStrings.overdueInstallmentsSectionTitle,
          icon: Icons.warning_amber_rounded,
          iconColor: IconColor.danger,
          badgeText: '$countFa قسط • ${formatAmount(totalOverdueAmount)}',
          badgeBg: BgColor.dangerLight,
          badgeTextColor: ContentColor.danger,
          onSeeAll: onSeeAll,
        ),
        const UiSpace.vertical(space: Space.s6),
        ...items.map(
          (inst) => Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: _InstallmentPreviewTileWidget(
              item: inst,
              formattedAmount: formatAmount(inst.remainingAmount),
              onTap: () => onTapPlan(inst.planId),
            ),
          ),
        ),
      ],
    );
  }
}

class NearestInstallmentsSectionWidget extends StatelessWidget {
  final List<UpcomingInstallmentPreviewEntity> items;
  final String Function(int amount) formatAmount;
  final VoidCallback onSeeAll;
  final ValueChanged<int> onTapPlan;

  const NearestInstallmentsSectionWidget({
    super.key,
    required this.items,
    required this.formatAmount,
    required this.onSeeAll,
    required this.onTapPlan,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashboardSectionHeaderWidget(
          title: AppStrings.nearestInstallmentsSectionTitle,
          icon: Icons.event_repeat_rounded,
          iconColor: IconColor.primary,
          onSeeAll: onSeeAll,
        ),
        const UiSpace.vertical(space: Space.s6),
        if (items.isEmpty)
          UiCard.medium(
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: BgColor.successLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.check_circle_outline_rounded,
                    color: IconColor.success,
                    size: 20,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: UiText.caption(
                    text: AppStrings.noNearestInstallments,
                    color: ContentColor.second,
                  ),
                ),
              ],
            ),
          )
        else
          ...items.map(
            (inst) => Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 8),
              child: _InstallmentPreviewTileWidget(
                item: inst,
                formattedAmount: formatAmount(inst.remainingAmount),
                onTap: () => onTapPlan(inst.planId),
              ),
            ),
          ),
      ],
    );
  }
}

class NearestChequesSectionWidget extends StatelessWidget {
  final List<UpcomingChequePreviewEntity> items;
  final String Function(int amount) formatAmount;
  final VoidCallback onSeeAll;
  final ValueChanged<int> onTapCheque;

  const NearestChequesSectionWidget({
    super.key,
    required this.items,
    required this.formatAmount,
    required this.onSeeAll,
    required this.onTapCheque,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashboardSectionHeaderWidget(
          title: AppStrings.nearestChequesSectionTitle,
          icon: Icons.confirmation_number_outlined,
          iconColor: IconColor.warning,
          onSeeAll: onSeeAll,
        ),
        const UiSpace.vertical(space: Space.s6),
        if (items.isEmpty)
          UiCard.medium(
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: BgColor.third,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: IconColor.second,
                    size: 20,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: UiText.caption(
                    text: AppStrings.noNearestCheques,
                    color: ContentColor.second,
                  ),
                ),
              ],
            ),
          )
        else
          ...items.map(
            (cheque) => Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 8),
              child: _ChequePreviewTileWidget(
                cheque: cheque,
                formattedAmount: formatAmount(cheque.amount),
                onTap: () => onTapCheque(cheque.chequeId),
              ),
            ),
          ),
      ],
    );
  }
}

class UpcomingBillsSectionWidget extends StatelessWidget {
  final List<UpcomingBillPreviewEntity> items;
  final String Function(int amount) formatAmount;
  final VoidCallback onSeeAll;
  final ValueChanged<int> onTapBill;

  const UpcomingBillsSectionWidget({
    super.key,
    required this.items,
    required this.formatAmount,
    required this.onSeeAll,
    required this.onTapBill,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DashboardSectionHeaderWidget(
          title: AppStrings.upcomingBillsSectionTitle,
          icon: Icons.receipt_long_outlined,
          iconColor: IconColor.info,
          onSeeAll: onSeeAll,
        ),
        const UiSpace.vertical(space: Space.s6),
        ...items.map(
          (bill) => Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: _BillPreviewTileWidget(
              bill: bill,
              formattedAmount: bill.expectedAmount > 0
                  ? formatAmount(bill.expectedAmount)
                  : 'مبلغ متغیر',
              onTap: () => onTapBill(bill.billId),
            ),
          ),
        ),
      ],
    );
  }
}

class _InstallmentPreviewTileWidget extends StatelessWidget {
  final UpcomingInstallmentPreviewEntity item;
  final String formattedAmount;
  final VoidCallback onTap;

  const _InstallmentPreviewTileWidget({
    required this.item,
    required this.formattedAmount,
    required this.onTap,
  });

  IconData _leadingIcon() {
    return switch (item.category) {
      InstallmentCategory.bankLoan => Icons.account_balance_outlined,
      InstallmentCategory.personalInstallment => Icons.handshake_outlined,
      InstallmentCategory.storeBnpl => Icons.shopping_bag_outlined,
    };
  }

  String _relativeDueLabel() {
    if (item.isDueToday) return AppStrings.statusDueToday;
    if (item.isOverdue) {
      final days = CurrencyFormatter.toPersianDigits(
        '${item.daysOffsetFromToday.abs()}',
      );
      return '$days روز تاخیر';
    }
    final days = CurrencyFormatter.toPersianDigits(
      '${item.daysOffsetFromToday}',
    );
    return '$days روز مانده';
  }

  @override
  Widget build(BuildContext context) {
    final statusBg = item.isOverdue
        ? BgColor.dangerLight
        : item.isDueToday
            ? BgColor.warningLight
            : BgColor.primaryLight;
    final statusColor = item.isOverdue
        ? ContentColor.danger
        : item.isDueToday
            ? ContentColor.warning
            : ContentColor.primary;
    final instNumFa = CurrencyFormatter.toPersianDigits(
      '${item.installmentNumber}',
    );
    final providerPrefix = item.providerName.trim().isNotEmpty
        ? '${item.providerName} • '
        : '';

    return UiCard.medium(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _leadingIcon(),
              size: 19,
              color: statusColor,
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: item.planTitle,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s2),
                UiText.caption(
                  text:
                      '${providerPrefix}قسط $instNumFa • ${JalaliDateUtils.formatEpoch(item.dueDateEpoch)}',
                  color: ContentColor.second,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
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
                  text: formattedAmount,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s4),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: UiText.caption(
                    text: _relativeDueLabel(),
                    color: statusColor,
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

class _ChequePreviewTileWidget extends StatelessWidget {
  final UpcomingChequePreviewEntity cheque;
  final String formattedAmount;
  final VoidCallback onTap;

  const _ChequePreviewTileWidget({
    required this.cheque,
    required this.formattedAmount,
    required this.onTap,
  });

  String _relativeDueLabel() {
    if (cheque.isBounced) return 'برگشتی';
    if (cheque.isDueToday) return AppStrings.statusDueToday;
    if (cheque.isOverdue) {
      final days = CurrencyFormatter.toPersianDigits(
        '${cheque.daysOffsetFromToday.abs()}',
      );
      return '$days روز تاخیر';
    }
    final days = CurrencyFormatter.toPersianDigits(
      '${cheque.daysOffsetFromToday}',
    );
    return '$days روز مانده';
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = cheque.isOverdue || cheque.isBounced;
    final statusBg = isUrgent
        ? BgColor.dangerLight
        : cheque.isDueToday
            ? BgColor.warningLight
            : (cheque.type.isReceived
                ? BgColor.successLight
                : BgColor.warningLight);
    final statusColor = isUrgent
        ? ContentColor.danger
        : cheque.isDueToday
            ? ContentColor.warning
            : (cheque.type.isReceived
                ? ContentColor.success
                : ContentColor.warning);

    final metaParts = <String>[
      JalaliDateUtils.formatEpoch(cheque.dueDateEpoch),
      if (!cheque.isSayadRegistered) AppStrings.chequeSayadUnregisteredWarning,
      if (cheque.isLinkedToCommitment) 'متصل به تعهد',
    ];

    return UiCard.medium(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              cheque.type.isReceived
                  ? Icons.call_received_rounded
                  : Icons.call_made_rounded,
              size: 19,
              color: statusColor,
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: '${cheque.type.label} • ${cheque.bankName}',
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s2),
                UiText.caption(
                  text: metaParts.join(' • '),
                  color: !cheque.isSayadRegistered
                      ? ContentColor.danger
                      : ContentColor.second,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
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
                  text: formattedAmount,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s4),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: UiText.caption(
                    text: _relativeDueLabel(),
                    color: statusColor,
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

class _BillPreviewTileWidget extends StatelessWidget {
  final UpcomingBillPreviewEntity bill;
  final String formattedAmount;
  final VoidCallback onTap;

  const _BillPreviewTileWidget({
    required this.bill,
    required this.formattedAmount,
    required this.onTap,
  });

  IconData _leadingIcon() {
    return switch (bill.billKind) {
      RecurringBillKind.housing => Icons.home_work_outlined,
      RecurringBillKind.utility => Icons.bolt_outlined,
      RecurringBillKind.subscription => Icons.wifi_rounded,
      RecurringBillKind.insurance => Icons.shield_outlined,
      RecurringBillKind.educationCommute => Icons.school_outlined,
      RecurringBillKind.other => Icons.receipt_long_outlined,
    };
  }

  String _relativeDueLabel() {
    if (bill.isDueToday) return AppStrings.statusDueToday;
    if (bill.isOverdue) {
      final days = CurrencyFormatter.toPersianDigits(
        '${bill.daysOffsetFromToday.abs()}',
      );
      return '$days روز تاخیر';
    }
    final days = CurrencyFormatter.toPersianDigits(
      '${bill.daysOffsetFromToday}',
    );
    return '$days روز مانده';
  }

  @override
  Widget build(BuildContext context) {
    final statusBg = bill.isOverdue
        ? BgColor.dangerLight
        : bill.isDueToday
            ? BgColor.warningLight
            : BgColor.infoLight;
    final statusColor = bill.isOverdue
        ? ContentColor.danger
        : bill.isDueToday
            ? ContentColor.warning
            : ContentColor.info;

    return UiCard.medium(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _leadingIcon(),
              size: 19,
              color: statusColor,
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: bill.billTitle,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s2),
                UiText.caption(
                  text:
                      '${bill.billKind.label} • ${JalaliDateUtils.formatEpoch(bill.dueDateEpoch)}',
                  color: ContentColor.second,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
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
                  text: formattedAmount,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s4),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: UiText.caption(
                    text: _relativeDueLabel(),
                    color: statusColor,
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
