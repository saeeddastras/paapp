import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

String _formatRelativeDue(int daysOffset, {bool isBounced = false}) {
  if (isBounced) return 'برگشتی';
  if (daysOffset < 0) {
    return '${CurrencyFormatter.toPersianDigits('${daysOffset.abs()}')} روز تأخیر';
  }
  if (daysOffset == 0) return 'امروز';
  if (daysOffset == 1) return 'فردا';
  return '${CurrencyFormatter.toPersianDigits('$daysOffset')} روز مانده';
}

class HeroSafeToSpendCardWidget extends StatelessWidget {
  final DashboardSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final VoidCallback? onTapAccounts;
  final VoidCallback? onTapObligations;

  const HeroSafeToSpendCardWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    this.onTapAccounts,
    this.onTapObligations,
  });

  @override
  Widget build(BuildContext context) {
    final isHealthy = summary.safeToSpend >= 0;
    final scheduled = summary.monthlyTotalScheduled;
    final progress = summary.monthlyProgressRatio;
    final progressPercent =
        CurrencyFormatter.toPersianDigits('${(progress * 100).round()}%');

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
            color: BgColor.primary.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -32,
            end: -28,
            child: IgnorePointer(
              child: Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ContentColor.onPrimary.withValues(alpha: 0.08),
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
                    Expanded(
                      child: UiText.caption(
                        text: AppStrings.safeToSpend,
                        color: ContentColor.onPrimary.withValues(alpha: 0.88),
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isHealthy
                            ? ContentColor.onPrimary.withValues(alpha: 0.16)
                            : BgColor.dangerLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isHealthy
                                ? Icons.check_circle_outline_rounded
                                : Icons.warning_amber_rounded,
                            size: 13,
                            color: isHealthy
                                ? IconColor.onPrimary
                                : IconColor.danger,
                          ),
                          const UiSpace.horizontal(space: Space.s4),
                          UiText.tiny(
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
                  ],
                ),
                const UiSpace.vertical(space: Space.s8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: UiText.h2(
                    text: formatAmount(summary.safeToSpend),
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: ContentColor.onPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _HeroMetricCell(
                              label: AppStrings.totalBalance,
                              value: formatAmount(summary.totalBalance),
                              onTap: onTapAccounts,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            color:
                                ContentColor.onPrimary.withValues(alpha: 0.2),
                            margin: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                            ),
                          ),
                          Expanded(
                            child: _HeroMetricCell(
                              label: AppStrings.monthlyTotalCommitments,
                              value: formatAmount(summary.monthlyObligations),
                              onTap: onTapObligations,
                            ),
                          ),
                        ],
                      ),
                      if (scheduled > 0) ...[
                        const UiSpace.vertical(space: Space.s10),
                        Row(
                          children: [
                            Expanded(
                              child: UiText.tiny(
                                text:
                                    'پرداخت‌شده این ماه: ${formatAmount(summary.monthlyPaidAmount)}',
                                color: ContentColor.onPrimary
                                    .withValues(alpha: 0.85),
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const UiSpace.horizontal(space: Space.s6),
                            UiText.tiny(
                              text: progressPercent,
                              color: ContentColor.onPrimary,
                              maxLines: 1,
                            ),
                          ],
                        ),
                        const UiSpace.vertical(space: Space.s6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            backgroundColor:
                                ContentColor.onPrimary.withValues(alpha: 0.18),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              ContentColor.onPrimary,
                            ),
                          ),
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

class _HeroMetricCell extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _HeroMetricCell({
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        UiText.tiny(
          text: label,
          color: ContentColor.onPrimary.withValues(alpha: 0.82),
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
        const UiSpace.vertical(space: Space.s2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: UiText.t5(
            text: value,
            color: ContentColor.onPrimary,
            maxLines: 1,
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: content,
    );
  }
}

class DashboardAlertsStripWidget extends StatelessWidget {
  final List<ChequeCoverageEntity> chequeWarnings;
  final int overdueCount;
  final int overdueAmount;
  final String Function(int amount) formatAmount;
  final VoidCallback onTapChequeWarning;
  final VoidCallback onTapOverdue;

  const DashboardAlertsStripWidget({
    super.key,
    required this.chequeWarnings,
    required this.overdueCount,
    required this.overdueAmount,
    required this.formatAmount,
    required this.onTapChequeWarning,
    required this.onTapOverdue,
  });

  @override
  Widget build(BuildContext context) {
    if (chequeWarnings.isEmpty && overdueCount <= 0) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (chequeWarnings.isNotEmpty) ...[
          _CompactAlertPill(
            icon: Icons.account_balance_wallet_outlined,
            title: AppStrings.chequeCoverageAlertTitle,
            subtitle:
                '«${chequeWarnings.first.accountName}» • کسری ${formatAmount(chequeWarnings.first.deficitAmount)}',
            bgColor: chequeWarnings.first.windowDays <= 7
                ? BgColor.dangerLight
                : BgColor.warningLight,
            accentColor: chequeWarnings.first.windowDays <= 7
                ? ContentColor.danger
                : ContentColor.warning,
            onTap: onTapChequeWarning,
          ),
        ],
        if (chequeWarnings.isNotEmpty && overdueCount > 0)
          const UiSpace.vertical(space: Space.s8),
        if (overdueCount > 0)
          _CompactAlertPill(
            icon: Icons.error_outline_rounded,
            title:
                '${CurrencyFormatter.toPersianDigits('$overdueCount')} پرداخت معوق نیازمند پیگیری',
            subtitle: formatAmount(overdueAmount),
            bgColor: BgColor.dangerLight,
            accentColor: ContentColor.danger,
            onTap: onTapOverdue,
          ),
      ],
    );
  }
}

class _CompactAlertPill extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color bgColor;
  final Color accentColor;
  final VoidCallback onTap;

  const _CompactAlertPill({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UiText.t5(
                      text: title,
                      color: accentColor,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    UiText.tiny(
                      text: subtitle,
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s4),
              Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: accentColor,
              ),
            ],
          ),
        ),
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
            iconColor: IconColor.info,
            bgColor: BgColor.infoLight,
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  )
                : Icon(icon, size: 19, color: iconColor),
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

enum _PaymentFilter { all, installments, cheques, debts, bills }

enum _UnifiedPaymentKind { installment, cheque, debt, bill }

class _UnifiedPaymentItem {
  final _UnifiedPaymentKind kind;
  final String title;
  final String typeLabel;
  final int amount;
  final int dueDateEpoch;
  final int daysOffset;
  final bool isOverdue;
  final bool isDueToday;
  final bool isIncoming;
  final bool isBounced;
  final VoidCallback onTap;

  const _UnifiedPaymentItem({
    required this.kind,
    required this.title,
    required this.typeLabel,
    required this.amount,
    required this.dueDateEpoch,
    required this.daysOffset,
    required this.isOverdue,
    required this.isDueToday,
    this.isIncoming = false,
    this.isBounced = false,
    required this.onTap,
  });
}

class UnifiedUpcomingPaymentsSectionWidget extends StatefulWidget {
  final DashboardSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final void Function(int planId) onTapPlan;
  final VoidCallback onTapCheques;
  final void Function(int personId) onTapPerson;
  final VoidCallback onTapPersonsList;
  final void Function(int billId) onTapBill;
  final VoidCallback onSeeAllInstallments;
  final VoidCallback onSeeAllBills;

  const UnifiedUpcomingPaymentsSectionWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    required this.onTapPlan,
    required this.onTapCheques,
    required this.onTapPerson,
    required this.onTapPersonsList,
    required this.onTapBill,
    required this.onSeeAllInstallments,
    required this.onSeeAllBills,
  });

  @override
  State<UnifiedUpcomingPaymentsSectionWidget> createState() =>
      _UnifiedUpcomingPaymentsSectionWidgetState();
}

class _UnifiedUpcomingPaymentsSectionWidgetState
    extends State<UnifiedUpcomingPaymentsSectionWidget> {
  _PaymentFilter _filter = _PaymentFilter.all;

  List<_UnifiedPaymentItem> _buildAllItems() {
    final s = widget.summary;
    final items = <_UnifiedPaymentItem>[];
    final seenInstallments = <String>{};

    for (final inst in [...s.overdueInstallments, ...s.upcomingInstallments]) {
      final key =
          '${inst.planId}_${inst.installmentNumber}_${inst.dueDateEpoch}';
      if (!seenInstallments.add(key)) continue;
      items.add(
        _UnifiedPaymentItem(
          kind: _UnifiedPaymentKind.installment,
          title: inst.planTitle,
          typeLabel:
              'قسط ${CurrencyFormatter.toPersianDigits('${inst.installmentNumber}')}',
          amount: inst.remainingAmount,
          dueDateEpoch: inst.dueDateEpoch,
          daysOffset: inst.daysOffsetFromToday,
          isOverdue: inst.isOverdue,
          isDueToday: inst.isDueToday,
          onTap: () => widget.onTapPlan(inst.planId),
        ),
      );
    }

    for (final ch in s.upcomingCheques) {
      final isIssued = ch.type.isIssued;
      items.add(
        _UnifiedPaymentItem(
          kind: _UnifiedPaymentKind.cheque,
          title: '${isIssued ? 'چک صادره' : 'چک دریافتی'} • ${ch.bankName}',
          typeLabel: isIssued ? 'چک صادره' : 'چک دریافتی',
          amount: ch.amount,
          dueDateEpoch: ch.dueDateEpoch,
          daysOffset: ch.daysOffsetFromToday,
          isOverdue: ch.isOverdue,
          isDueToday: ch.isDueToday,
          isIncoming: !isIssued,
          isBounced: ch.isBounced,
          onTap: widget.onTapCheques,
        ),
      );
    }

    for (final debt in s.upcomingPersonDebts) {
      items.add(
        _UnifiedPaymentItem(
          kind: _UnifiedPaymentKind.debt,
          title: '${debt.personName} • ${debt.title}',
          typeLabel: 'قرض',
          amount: debt.remainingAmount,
          dueDateEpoch: debt.dueDateEpoch,
          daysOffset: debt.daysOffsetFromToday,
          isOverdue: debt.isOverdue,
          isDueToday: debt.isDueToday,
          onTap: () => widget.onTapPerson(debt.personId),
        ),
      );
    }

    for (final bill in s.upcomingBills) {
      items.add(
        _UnifiedPaymentItem(
          kind: _UnifiedPaymentKind.bill,
          title: bill.billTitle,
          typeLabel: 'قبض / ثابت',
          amount: bill.expectedAmount,
          dueDateEpoch: bill.dueDateEpoch,
          daysOffset: bill.daysOffsetFromToday,
          isOverdue: bill.isOverdue,
          isDueToday: bill.isDueToday,
          onTap: () => widget.onTapBill(bill.billId),
        ),
      );
    }

    items.sort((a, b) => a.dueDateEpoch.compareTo(b.dueDateEpoch));
    return items;
  }

  List<_UnifiedPaymentItem> _filteredItems(List<_UnifiedPaymentItem> all) {
    final list = switch (_filter) {
      _PaymentFilter.all => all,
      _PaymentFilter.installments =>
        all.where((e) => e.kind == _UnifiedPaymentKind.installment).toList(),
      _PaymentFilter.cheques =>
        all.where((e) => e.kind == _UnifiedPaymentKind.cheque).toList(),
      _PaymentFilter.debts =>
        all.where((e) => e.kind == _UnifiedPaymentKind.debt).toList(),
      _PaymentFilter.bills =>
        all.where((e) => e.kind == _UnifiedPaymentKind.bill).toList(),
    };
    return list.take(6).toList();
  }

  void _onSeeAll() {
    switch (_filter) {
      case _PaymentFilter.all:
      case _PaymentFilter.installments:
        widget.onSeeAllInstallments();
      case _PaymentFilter.cheques:
        widget.onTapCheques();
      case _PaymentFilter.debts:
        widget.onTapPersonsList();
      case _PaymentFilter.bills:
        widget.onSeeAllBills();
    }
  }

  @override
  Widget build(BuildContext context) {
    final allItems = _buildAllItems();
    final hasBills = widget.summary.upcomingBills.isNotEmpty;
    if (_filter == _PaymentFilter.bills && !hasBills) {
      _filter = _PaymentFilter.all;
    }
    final visibleItems = _filteredItems(allItems);
    final showUndatedDebtRow = _filter == _PaymentFilter.debts &&
        visibleItems.isEmpty &&
        widget.summary.totalDebtToPersons > 0;

    final instCount = allItems
        .where((e) => e.kind == _UnifiedPaymentKind.installment)
        .length;
    final chequeCount =
        allItems.where((e) => e.kind == _UnifiedPaymentKind.cheque).length;
    final debtCount =
        allItems.where((e) => e.kind == _UnifiedPaymentKind.debt).length;
    final billCount =
        allItems.where((e) => e.kind == _UnifiedPaymentKind.bill).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.event_note_rounded,
              size: 19,
              color: IconColor.primary,
            ),
            const UiSpace.horizontal(space: Space.s6),
            Expanded(
              child: UiText.t3(
                text: AppStrings.upcomingPaymentsTitle,
                color: ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: _onSeeAll,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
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
        const UiSpace.vertical(space: Space.s8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: AppStrings.paymentFilterAll,
                count: allItems.length,
                selected: _filter == _PaymentFilter.all,
                onTap: () => setState(() => _filter = _PaymentFilter.all),
              ),
              const UiSpace.horizontal(space: Space.s6),
              _FilterPill(
                label: AppStrings.paymentFilterInstallments,
                count: instCount,
                selected: _filter == _PaymentFilter.installments,
                onTap: () =>
                    setState(() => _filter = _PaymentFilter.installments),
              ),
              const UiSpace.horizontal(space: Space.s6),
              _FilterPill(
                label: AppStrings.paymentFilterCheques,
                count: chequeCount,
                selected: _filter == _PaymentFilter.cheques,
                onTap: () => setState(() => _filter = _PaymentFilter.cheques),
              ),
              const UiSpace.horizontal(space: Space.s6),
              _FilterPill(
                label: AppStrings.paymentFilterDebts,
                count: debtCount,
                selected: _filter == _PaymentFilter.debts,
                onTap: () => setState(() => _filter = _PaymentFilter.debts),
              ),
              if (hasBills) ...[
                const UiSpace.horizontal(space: Space.s6),
                _FilterPill(
                  label: AppStrings.paymentFilterBills,
                  count: billCount,
                  selected: _filter == _PaymentFilter.bills,
                  onTap: () => setState(() => _filter = _PaymentFilter.bills),
                ),
              ],
            ],
          ),
        ),
        const UiSpace.vertical(space: Space.s10),
        Container(
          decoration: BoxDecoration(
            color: BgColor.second,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BorderColor.first),
          ),
          clipBehavior: Clip.antiAlias,
          child: showUndatedDebtRow
              ? _UndatedDebtSummaryRow(
                  totalDebt: widget.summary.totalDebtToPersons,
                  formatAmount: widget.formatAmount,
                  onTap: widget.onTapPersonsList,
                )
              : visibleItems.isEmpty
                  ? Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 16,
                        vertical: 22,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.task_alt_rounded,
                            size: 20,
                            color: IconColor.success,
                          ),
                          const UiSpace.horizontal(space: Space.s8),
                          Expanded(
                            child: UiText.caption(
                              text: _filter == _PaymentFilter.all
                                  ? AppStrings.noUpcomingPayments
                                  : AppStrings.noUpcomingPaymentsInCategory,
                              color: ContentColor.second,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < visibleItems.length; i++) ...[
                          _UnifiedPaymentRow(
                            item: visibleItems[i],
                            formatAmount: widget.formatAmount,
                          ),
                          if (i < visibleItems.length - 1)
                            Divider(
                              height: 1,
                              indent: 58,
                              color: BorderColor.divider,
                            ),
                        ],
                      ],
                    ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final display = count > 0
        ? '$label (${CurrencyFormatter.toPersianDigits('$count')})'
        : label;
    return Material(
      color: selected ? BgColor.primary : BgColor.second,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? BgColor.primary : BorderColor.first,
            ),
          ),
          child: UiText.caption(
            text: display,
            color: selected ? ContentColor.onPrimary : ContentColor.second,
            maxLines: 1,
          ),
        ),
      ),
    );
  }
}

class _UnifiedPaymentRow extends StatelessWidget {
  final _UnifiedPaymentItem item;
  final String Function(int amount) formatAmount;

  const _UnifiedPaymentRow({
    required this.item,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final isUrgent = item.isOverdue || item.isBounced;
    final (IconData icon, Color iconBg, Color iconFg) = switch (item.kind) {
      _UnifiedPaymentKind.installment => (
          Icons.calendar_month_rounded,
          isUrgent ? BgColor.dangerLight : BgColor.primaryLight,
          isUrgent ? IconColor.danger : IconColor.primary,
        ),
      _UnifiedPaymentKind.cheque => (
          Icons.receipt_long_rounded,
          item.isIncoming
              ? BgColor.successLight
              : (isUrgent ? BgColor.dangerLight : BgColor.warningLight),
          item.isIncoming
              ? IconColor.success
              : (isUrgent ? IconColor.danger : IconColor.warning),
        ),
      _UnifiedPaymentKind.debt => (
          Icons.handshake_outlined,
          isUrgent ? BgColor.dangerLight : BgColor.infoLight,
          isUrgent ? IconColor.danger : IconColor.info,
        ),
      _UnifiedPaymentKind.bill => (
          Icons.bolt_rounded,
          isUrgent ? BgColor.dangerLight : BgColor.accentLight,
          isUrgent ? IconColor.danger : IconColor.accent,
        ),
    };

    final dueLabel = _formatRelativeDue(
      item.daysOffset,
      isBounced: item.isBounced,
    );
    final dateText = JalaliDateUtils.formatEpoch(item.dueDateEpoch);
    final metaColor = isUrgent
        ? ContentColor.danger
        : (item.isDueToday ? ContentColor.warning : ContentColor.second);
    final amountColor = item.isIncoming
        ? ContentColor.success
        : (isUrgent ? ContentColor.danger : ContentColor.first);

    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: iconFg),
            ),
            const UiSpace.horizontal(space: Space.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  UiText.t5(
                    text: item.title,
                    color: ContentColor.first,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                  const UiSpace.vertical(space: Space.s2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      UiText.tiny(
                        text: '${item.typeLabel} • $dateText',
                        color: ContentColor.third,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      UiText.tiny(
                        text: dueLabel,
                        color: metaColor,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const UiSpace.horizontal(space: Space.s8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 98),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: UiText.t5(
                  text: formatAmount(item.amount),
                  color: amountColor,
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UndatedDebtSummaryRow extends StatelessWidget {
  final int totalDebt;
  final String Function(int amount) formatAmount;
  final VoidCallback onTap;

  const _UndatedDebtSummaryRow({
    required this.totalDebt,
    required this.formatAmount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: BgColor.infoLight,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.handshake_outlined,
                size: 18,
                color: IconColor.info,
              ),
            ),
            const UiSpace.horizontal(space: Space.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiText.t5(
                    text: AppStrings.remainingDebtsLabel,
                    color: ContentColor.first,
                  ),
                  UiText.tiny(
                    text: 'بدون تاریخ سررسید ثبت‌شده • برای جزئیات بزنید',
                    color: ContentColor.third,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const UiSpace.horizontal(space: Space.s8),
            UiText.t5(
              text: formatAmount(totalDebt),
              color: ContentColor.danger,
            ),
          ],
        ),
      ),
    );
  }
}

class CompactReportsSummaryCardWidget extends StatefulWidget {
  final DashboardSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final VoidCallback onTapAccounts;
  final VoidCallback onTapInstallments;
  final VoidCallback onTapCheques;
  final VoidCallback onTapPersons;

  const CompactReportsSummaryCardWidget({
    super.key,
    required this.summary,
    required this.formatAmount,
    required this.onTapAccounts,
    required this.onTapInstallments,
    required this.onTapCheques,
    required this.onTapPersons,
  });

  @override
  State<CompactReportsSummaryCardWidget> createState() =>
      _CompactReportsSummaryCardWidgetState();
}

class _CompactReportsSummaryCardWidgetState
    extends State<CompactReportsSummaryCardWidget> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final netPos = s.netFinancialPosition;
    final isNetPositive = netPos >= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.pie_chart_outline_rounded,
              size: 19,
              color: IconColor.primary,
            ),
            const UiSpace.horizontal(space: Space.s6),
            Expanded(
              child: UiText.t3(
                text: AppStrings.dashboardSummaryReportsTitle,
                color: ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  UiText.caption(
                    text: _expanded
                        ? AppStrings.lessDetailsAction
                        : AppStrings.moreDetailsAction,
                    color: ContentColor.primary,
                  ),
                  const UiSpace.horizontal(space: Space.s2),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: IconColor.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
        const UiSpace.vertical(space: Space.s8),
        Container(
          padding: const EdgeInsetsDirectional.all(14),
          decoration: BoxDecoration(
            color: BgColor.second,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: BorderColor.first),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _CompactReportTile(
                      label: 'موجودی کل',
                      value: widget.formatAmount(s.totalBalance),
                      hint:
                          '${CurrencyFormatter.toPersianDigits('${s.activeAccountsCount}')} حساب فعال',
                      icon: Icons.account_balance_rounded,
                      tintBg: BgColor.successLight,
                      tintFg: IconColor.success,
                      onTap: widget.onTapAccounts,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s10),
                  Expanded(
                    child: _CompactReportTile(
                      label: 'مانده اقساط',
                      value: widget
                          .formatAmount(s.totalRemainingInstallmentsDebt),
                      hint:
                          '${CurrencyFormatter.toPersianDigits('${s.totalRemainingInstallmentsCount}')} قسط باقی‌مانده',
                      icon: Icons.calendar_today_rounded,
                      tintBg: BgColor.primaryLight,
                      tintFg: IconColor.primary,
                      onTap: widget.onTapInstallments,
                    ),
                  ),
                ],
              ),
              const UiSpace.vertical(space: Space.s10),
              Row(
                children: [
                  Expanded(
                    child: _CompactReportTile(
                      label: 'چک صادره',
                      value: widget.formatAmount(s.pendingIssuedChequesAmount),
                      hint:
                          '${CurrencyFormatter.toPersianDigits('${s.pendingIssuedChequesCount}')} چک در جریان',
                      icon: Icons.receipt_long_rounded,
                      tintBg: BgColor.warningLight,
                      tintFg: IconColor.warning,
                      onTap: widget.onTapCheques,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s10),
                  Expanded(
                    child: _CompactReportTile(
                      label: s.totalDebtToPersons >= s.totalReceivableFromPersons
                          ? AppStrings.remainingDebtsLabel
                          : AppStrings.receivableFromPersonsLabel,
                      value: widget.formatAmount(
                        s.totalDebtToPersons >= s.totalReceivableFromPersons
                            ? s.totalDebtToPersons
                            : s.totalReceivableFromPersons,
                      ),
                      hint: s.totalDebtToPersons > 0 &&
                              s.totalReceivableFromPersons > 0
                          ? 'طلب: ${widget.formatAmount(s.totalReceivableFromPersons)}'
                          : 'حساب اشخاص',
                      icon: Icons.people_outline_rounded,
                      tintBg: BgColor.infoLight,
                      tintFg: IconColor.info,
                      onTap: widget.onTapPersons,
                    ),
                  ),
                ],
              ),
              const UiSpace.vertical(space: Space.s12),
              Divider(height: 1, color: BorderColor.divider),
              const UiSpace.vertical(space: Space.s10),
              Row(
                children: [
                  UiText.caption(
                    text: AppStrings.netFinancialPositionLabel,
                    color: ContentColor.second,
                  ),
                  const Spacer(),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: UiText.t4(
                        text: widget.formatAmount(netPos),
                        color: isNetPositive
                            ? ContentColor.success
                            : ContentColor.danger,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
              if (_expanded) ...[
                const UiSpace.vertical(space: Space.s12),
                Divider(height: 1, color: BorderColor.divider),
                const UiSpace.vertical(space: Space.s12),
                _ExpandedDetailRow(
                  label: AppStrings.next7DaysTitle,
                  value: widget.formatAmount(s.next7DaysCommitmentsAmount),
                ),
                const UiSpace.vertical(space: Space.s6),
                _ExpandedDetailRow(
                  label: AppStrings.issuedChequesPendingLabel,
                  value:
                      '${widget.formatAmount(s.pendingIssuedChequesAmount)} (${CurrencyFormatter.toPersianDigits('${s.pendingIssuedChequesCount}')})',
                ),
                const UiSpace.vertical(space: Space.s6),
                _ExpandedDetailRow(
                  label: AppStrings.receivedChequesPendingLabel,
                  value:
                      '${widget.formatAmount(s.pendingReceivedChequesAmount)} (${CurrencyFormatter.toPersianDigits('${s.pendingReceivedChequesCount}')})',
                  valueColor: ContentColor.success,
                ),
                if (s.monthlyInstallmentsCommitment > 0 ||
                    s.monthlyBillsCommitment > 0 ||
                    s.monthlyChequesCommitment > 0) ...[
                  const UiSpace.vertical(space: Space.s10),
                  UiText.tiny(
                    text: 'تفکیک تعهدات ماه جاری',
                    color: ContentColor.third,
                  ),
                  const UiSpace.vertical(space: Space.s6),
                  if (s.monthlyInstallmentsCommitment > 0)
                    _ExpandedDetailRow(
                      label: 'اقساط ماه',
                      value:
                          widget.formatAmount(s.monthlyInstallmentsCommitment),
                    ),
                  if (s.monthlyBillsCommitment > 0) ...[
                    const UiSpace.vertical(space: Space.s4),
                    _ExpandedDetailRow(
                      label: 'هزینه ثابت و قبوض',
                      value: widget.formatAmount(s.monthlyBillsCommitment),
                    ),
                  ],
                  if (s.monthlyChequesCommitment > 0) ...[
                    const UiSpace.vertical(space: Space.s4),
                    _ExpandedDetailRow(
                      label: 'چک‌های صادره ماه',
                      value: widget.formatAmount(s.monthlyChequesCommitment),
                    ),
                  ],
                ],
                if (s.categoryDebtBreakdown.isNotEmpty) ...[
                  const UiSpace.vertical(space: Space.s10),
                  UiText.tiny(
                    text: 'تفکیک دسته‌بندی بدهی اقساط',
                    color: ContentColor.third,
                  ),
                  const UiSpace.vertical(space: Space.s6),
                  ...s.categoryDebtBreakdown.map((cat) {
                    final total = s.totalRemainingInstallmentsDebt <= 0
                        ? 1
                        : s.totalRemainingInstallmentsDebt;
                    final ratio = (cat.remainingAmount / total).clamp(0.0, 1.0);
                    final barColor = switch (cat.category) {
                      InstallmentCategory.bankLoan => BgColor.primary,
                      InstallmentCategory.personalInstallment => BgColor.info,
                      InstallmentCategory.storeBnpl => BgColor.accent,
                    };
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ExpandedDetailRow(
                            label: cat.category.label,
                            value: widget.formatAmount(cat.remainingAmount),
                          ),
                          const UiSpace.vertical(space: Space.s4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 5,
                              backgroundColor: BgColor.third,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactReportTile extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final IconData icon;
  final Color tintBg;
  final Color tintFg;
  final VoidCallback onTap;

  const _CompactReportTile({
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BgColor.first,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: tintBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 14, color: tintFg),
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  Expanded(
                    child: UiText.tiny(
                      text: label,
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const UiSpace.vertical(space: Space.s8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: UiText.t5(
                  text: value,
                  color: ContentColor.first,
                  maxLines: 1,
                ),
              ),
              const UiSpace.vertical(space: Space.s2),
              UiText.tiny(
                text: hint,
                color: ContentColor.third,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ExpandedDetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: UiText.caption(
            text: label,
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
            child: UiText.caption(
              text: value,
              color: valueColor ?? ContentColor.first,
              maxLines: 1,
            ),
          ),
        ),
      ],
    );
  }
}
