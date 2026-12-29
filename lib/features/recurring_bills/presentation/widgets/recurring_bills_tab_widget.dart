import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/bill_payment_sheet_widget.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/recurring_bill_card_widget.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class RecurringBillsTabWidget extends StatelessWidget {
  final RecurringBillsController controller;
  final VoidCallback onAddBill;

  const RecurringBillsTabWidget({
    super.key,
    required this.controller,
    required this.onAddBill,
  });

  Future<void> _openDetail(int billId) async {
    await Get.toNamed(AppRoutes.recurringBillDetail, arguments: billId);
    await controller.loadBills();
  }

  Future<void> _quickPay(
    BuildContext context,
    RecurringBillSummaryEntity summary,
    BillOccurrenceEntity occurrence,
  ) async {
    final occId = occurrence.id;
    if (occId == null) return;
    final res = await showBillPaymentSheet(
      context: context,
      bill: summary.bill,
      occurrence: occurrence,
      suggestedAmount: summary.effectiveAmountFor(occurrence),
      activeAccounts: controller.activeAccounts,
    );
    if (res == null) return;

    final payRes = await controller.payOccurrence(
      occurrenceId: occId,
      paidAmount: res.paidAmount,
      paidDateEpoch: res.paidDateEpoch,
      accountId: res.accountId,
      trackingCode: res.trackingCode,
      localReceiptSourcePath: res.localReceiptSourcePath,
      note: res.note,
    );
    switch (payRes) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.billPaySuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _quickSkip(BillOccurrenceEntity occurrence) async {
    final occId = occurrence.id;
    if (occId == null) return;
    final res = await controller.skipOccurrence(occId);
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.billSkipSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _toggleActive(RecurringBillSummaryEntity summary) async {
    final id = summary.bill.id;
    if (id == null) return;
    final nextActive = !summary.bill.isActive;
    final res = await controller.toggleBillActive(id, nextActive);
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(
          nextActive ? 'هزینه ثابت فعال شد' : 'هزینه ثابت موقتاً متوقف شد',
          delay: 180,
        );
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BillsSummaryBannerWidget(controller: controller),
        const UiSpace.vertical(space: Space.s12),
        Obx(
          () => UiTextField(
            controller: controller.searchController,
            hint: AppStrings.recurringBillsSearchHint,
            onChanged: (v) => controller.setSearchQuery(v ?? ''),
            suffixIcon: controller.searchQuery.value.isNotEmpty
                ? IconButton(
                    onPressed: controller.clearSearch,
                    icon: Icon(Icons.close_rounded, color: IconColor.second),
                  )
                : Icon(Icons.search_rounded, color: IconColor.second),
          ),
        ),
        const UiSpace.vertical(space: Space.s8),
        SizedBox(
          height: 44,
          child: Obx(() {
            final active = controller.selectedFilter.value;
            return ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: RecurringBillFilter.values.length,
              separatorBuilder: (_, _) =>
                  const UiSpace.horizontal(space: Space.s6),
              itemBuilder: (_, index) {
                final filter = RecurringBillFilter.values[index];
                final isSelected = active == filter;
                return ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: UiText.caption(
                    text: filter.label,
                    color: isSelected
                        ? ContentColor.onPrimary
                        : ContentColor.first,
                  ),
                  selected: isSelected,
                  selectedColor: BgColor.primary,
                  backgroundColor: BgColor.second,
                  side: BorderSide(
                    color: isSelected ? BorderColor.primary : BorderColor.first,
                  ),
                  onSelected: (_) => controller.setFilter(filter),
                );
              },
            );
          }),
        ),
        const UiSpace.vertical(space: Space.s8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.loadBills,
            child: Obx(() {
              if (controller.isLoading.value) {
                return Center(child: UiLoading.medium());
              }
              final error = controller.errorMessage.value;
              if (error != null) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: 24,
                    ),
                    child: UiMessageBox.ghost(
                      type: MessageBoxType.error,
                      title: AppStrings.unexpectedError,
                      content: error,
                    ),
                  ),
                );
              }
              if (controller.displayedBills.isEmpty) {
                return EmptyStateWidget(
                  message: AppStrings.noRecurringBillsEmpty,
                  actionLabel: AppStrings.addRecurringBillFab,
                  onAction: onAddBill,
                );
              }
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(top: 4, bottom: 88),
                itemCount: controller.displayedBills.length,
                separatorBuilder: (_, _) =>
                    const UiSpace.vertical(space: Space.s8),
                itemBuilder: (itemContext, index) {
                  final summary = controller.displayedBills[index];
                  return RecurringBillCardWidget(
                    summary: summary,
                    formatAmount: controller.formatAmount,
                    onTap: () {
                      final id = summary.bill.id;
                      if (id != null) _openDetail(id);
                    },
                    onQuickPay: (occ) => _quickPay(itemContext, summary, occ),
                    onQuickSkip: _quickSkip,
                    onToggleActive: () => _toggleActive(summary),
                  );
                },
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _BillsSummaryBannerWidget extends StatelessWidget {
  final RecurringBillsController controller;

  const _BillsSummaryBannerWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final overdueCount = controller.overdueBillsCount.value;
      final renewalDue = controller.renewalDueCount.value;
      final pct = (controller.monthlyProgress.value * 100).round();
      final pctFa = '${JalaliDateUtils.toPersianDigits('$pct')}٪';

      return UiCard.medium(
        color: BgColor.infoLight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.caption(
                        text: 'باقی‌مانده هزینه‌های ثابت این ماه',
                        color: ContentColor.second,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: UiText.t3(
                          text: controller.formatAmount(
                            controller.monthlyRemainingTotal.value,
                          ),
                          color: ContentColor.info,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: overdueCount > 0
                          ? BgColor.dangerLight
                          : BgColor.successLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: UiText.caption(
                      text: overdueCount > 0
                          ? '${JalaliDateUtils.toPersianDigits('$overdueCount')} قبض معوق'
                          : 'بدون معوقه',
                      color: overdueCount > 0
                          ? ContentColor.danger
                          : ContentColor.success,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const UiSpace.vertical(space: Space.s8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _BillChipWidget(
                  label:
                      'پرداخت‌شده: ${controller.formatAmount(controller.monthlyPaidTotal.value)}',
                ),
                _BillChipWidget(
                  label:
                      'فعال: ${JalaliDateUtils.toPersianDigits('${controller.activeBillsCount.value}')}',
                ),
                if (renewalDue > 0)
                  _BillChipWidget(
                    label:
                        'نیازمند تمدید: ${JalaliDateUtils.toPersianDigits('$renewalDue')}',
                  ),
              ],
            ),
            const UiSpace.vertical(space: Space.s10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: controller.monthlyProgress.value,
                      minHeight: 7,
                      backgroundColor: BgColor.second,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        overdueCount > 0
                            ? ContentColor.danger
                            : ContentColor.info,
                      ),
                    ),
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: UiText.caption(
                    text: 'پرداخت ماه $pctFa',
                    color: ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _BillChipWidget extends StatelessWidget {
  final String label;

  const _BillChipWidget({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: BgColor.second,
        borderRadius: BorderRadius.circular(10),
      ),
      child: UiText.tiny(
        text: label,
        color: ContentColor.first,
        maxLines: 1,
        textOverflow: TextOverflow.ellipsis,
      ),
    );
  }
}
