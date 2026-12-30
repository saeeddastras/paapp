import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/cheques/presentation/widgets/add_edit_cheque_sheet_widget.dart';
import 'package:paapp/features/cheques/presentation/widgets/cheques_tab_widget.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/installments/presentation/widgets/installment_plan_card_widget.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/recurring_bills_tab_widget.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class InstallmentsScreen extends StatefulWidget {
  final bool isRootTab;
  final int initialSubTabIndex;

  const InstallmentsScreen({
    super.key,
    this.isRootTab = false,
    this.initialSubTabIndex = 0,
  });

  @override
  State<InstallmentsScreen> createState() => _InstallmentsScreenState();
}

class _InstallmentsScreenState extends State<InstallmentsScreen> {
  late int _localSubTabIndex;

  InstallmentsController get _installmentsController =>
      Get.find<InstallmentsController>();

  RecurringBillsController? get _billsController =>
      Get.isRegistered<RecurringBillsController>()
          ? Get.find<RecurringBillsController>()
          : null;

  ChequesController? get _chequesController =>
      Get.isRegistered<ChequesController>()
          ? Get.find<ChequesController>()
          : null;

  MainNavigationController? get _mainNav =>
      widget.isRootTab && Get.isRegistered<MainNavigationController>()
          ? Get.find<MainNavigationController>()
          : null;

  @override
  void initState() {
    super.initState();
    _localSubTabIndex = widget.initialSubTabIndex;
  }

  int get _activeSubTabIndex =>
      _mainNav?.commitmentsSubTabIndex.value ?? _localSubTabIndex;

  void _selectSubTab(int index) {
    final nav = _mainNav;
    if (nav != null) {
      nav.setCommitmentsSubTab(index);
    } else {
      setState(() => _localSubTabIndex = index);
      if (index == 0) {
        _installmentsController.loadPlans();
      } else if (index == 1) {
        _billsController?.loadBills();
      } else if (index == 2) {
        _chequesController?.loadCheques();
      }
    }
  }

  Future<void> _openAddPlan() async {
    final created = await Get.toNamed(AppRoutes.addInstallmentPlan);
    if (created == true) {
      await _installmentsController.loadPlans();
      await _chequesController?.loadCheques();
    }
  }

  Future<void> _openAddBill() async {
    final created = await Get.toNamed(AppRoutes.addRecurringBill);
    if (created == true) {
      await _billsController?.loadBills();
    }
  }

  Future<void> _openAddCheque(BuildContext context) async {
    final chequesCtrl = _chequesController;
    if (chequesCtrl == null) return;
    final payload = await showAddEditChequeSheet(
      context: context,
      activeAccounts: chequesCtrl.activeAccounts,
      persons: chequesCtrl.persons,
    );
    if (payload == null) return;
    final res = await chequesCtrl.createCheque(
      type: payload.type,
      sayadiId: payload.sayadiId,
      amount: payload.amount,
      dueDateEpoch: payload.dueDateEpoch,
      bankName: payload.bankName,
      accountId: payload.accountId,
      personId: payload.personId,
      isSayadRegistered: payload.isSayadRegistered,
      localReceiptSourcePath: payload.localReceiptSourcePath,
      note: payload.note,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.chequeCreateSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _openPlanDetail(int planId) async {
    await Get.toNamed(AppRoutes.installmentPlanDetail, arguments: planId);
    await _installmentsController.loadPlans();
    await _chequesController?.loadCheques();
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) {
        final nav = _mainNav;
        if (nav != null) {
          return Obx(() => _buildScaffold(context, nav.commitmentsSubTabIndex.value));
        }
        return _buildScaffold(context, _activeSubTabIndex);
      },
    );
  }

  Widget _buildScaffold(BuildContext context, int subTabIndex) {
    final billsCtrl = _billsController;
    final chequesCtrl = _chequesController;
    final isBillsTab = subTabIndex == 1 && billsCtrl != null;
    final isChequesTab = subTabIndex == 2 && chequesCtrl != null;
    final showSwitcher = billsCtrl != null || chequesCtrl != null;

    final fabLabel = isChequesTab
        ? AppStrings.addChequeFab
        : isBillsTab
            ? AppStrings.addRecurringBillFab
            : 'افزودن طرح';

    return Scaffold(
      backgroundColor: BgColor.first,
      appBar: UiAppBar(
        title: AppStrings.installmentsTitle,
        showLeading: !widget.isRootTab,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: widget.isRootTab
            ? 'installments_root_fab'
            : 'installments_page_fab',
        backgroundColor: BgColor.primary,
        foregroundColor: ContentColor.onPrimary,
        onPressed: isChequesTab
            ? () => _openAddCheque(context)
            : isBillsTab
                ? _openAddBill
                : _openAddPlan,
        icon: const Icon(Icons.add),
        label: UiText.t4(
          text: fabLabel,
          color: ContentColor.onPrimary,
        ),
      ),
      body: UiContentArea(
        hasScroll: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const UiSpace.vertical(space: Space.s8),
            if (showSwitcher) ...[
              _CommitmentsSubTabSwitcherWidget(
                selectedIndex: subTabIndex,
                installmentsController: _installmentsController,
                billsController: billsCtrl,
                chequesController: chequesCtrl,
                onSelect: _selectSubTab,
              ),
              const UiSpace.vertical(space: Space.s10),
            ],
            Expanded(
              child: isChequesTab
                  ? ChequesTabWidget(
                      controller: chequesCtrl,
                      onAddCheque: () => _openAddCheque(context),
                    )
                  : isBillsTab
                      ? RecurringBillsTabWidget(
                          controller: billsCtrl,
                          onAddBill: _openAddBill,
                        )
                      : _InstallmentsTabBodyWidget(
                          controller: _installmentsController,
                          onAddPlan: _openAddPlan,
                          onOpenPlanDetail: _openPlanDetail,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommitmentsSubTabSwitcherWidget extends StatelessWidget {
  final int selectedIndex;
  final InstallmentsController installmentsController;
  final RecurringBillsController? billsController;
  final ChequesController? chequesController;
  final ValueChanged<int> onSelect;

  const _CommitmentsSubTabSwitcherWidget({
    required this.selectedIndex,
    required this.installmentsController,
    required this.billsController,
    required this.chequesController,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final showThree = billsController != null && chequesController != null;
    return Container(
      padding: const EdgeInsetsDirectional.all(4),
      decoration: BoxDecoration(
        color: BgColor.second,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BorderColor.first),
      ),
      child: Row(
        children: [
          Expanded(
            child: Obx(
              () => _SubTabPillWidget(
                label: showThree
                    ? AppStrings.installmentsShortTabLabel
                    : AppStrings.installmentsTabLabel,
                overdueCount: installmentsController.overduePlansCount.value,
                selected: selectedIndex == 0,
                onTap: () => onSelect(0),
              ),
            ),
          ),
          if (billsController != null) ...[
            const SizedBox(width: 4),
            Expanded(
              child: Obx(
                () => _SubTabPillWidget(
                  label: showThree
                      ? AppStrings.recurringBillsShortTabLabel
                      : AppStrings.recurringBillsTabLabel,
                  overdueCount: billsController!.overdueBillsCount.value,
                  selected: selectedIndex == 1,
                  onTap: () => onSelect(1),
                ),
              ),
            ),
          ],
          if (chequesController != null) ...[
            const SizedBox(width: 4),
            Expanded(
              child: Obx(
                () => _SubTabPillWidget(
                  label: AppStrings.chequesTabLabel,
                  overdueCount: chequesController!.overdueOrBouncedCount.value,
                  selected: selectedIndex == 2,
                  onTap: () => onSelect(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SubTabPillWidget extends StatelessWidget {
  final String label;
  final int overdueCount;
  final bool selected;
  final VoidCallback onTap;

  const _SubTabPillWidget({
    required this.label,
    required this.overdueCount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 4,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected ? BgColor.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: UiText.caption(
                text: label,
                color: selected ? ContentColor.onPrimary : ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
            if (overdueCount > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 5,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: selected ? BgColor.danger : BgColor.dangerLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: UiText.tiny(
                  text: JalaliDateUtils.toPersianDigits('$overdueCount'),
                  color: selected
                      ? ContentColor.onDanger
                      : ContentColor.danger,
                  maxLines: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InstallmentsTabBodyWidget extends StatelessWidget {
  final InstallmentsController controller;
  final VoidCallback onAddPlan;
  final ValueChanged<int> onOpenPlanDetail;

  const _InstallmentsTabBodyWidget({
    required this.controller,
    required this.onAddPlan,
    required this.onOpenPlanDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryBannerWidget(controller: controller),
        const UiSpace.vertical(space: Space.s12),
        Obx(
          () => UiTextField(
            controller: controller.searchController,
            hint: 'جستجو در عنوان، بانک، فروشگاه، کد یا صیادی...',
            onChanged: (v) => controller.setSearchQuery(v ?? ''),
            suffixIcon: controller.searchQuery.value.isNotEmpty
                ? IconButton(
                    onPressed: controller.clearSearch,
                    icon: Icon(
                      Icons.close_rounded,
                      color: IconColor.second,
                    ),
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
              itemCount: InstallmentPlanFilter.values.length,
              separatorBuilder: (_, _) =>
                  const UiSpace.horizontal(space: Space.s6),
              itemBuilder: (_, index) {
                final filter = InstallmentPlanFilter.values[index];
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
            onRefresh: controller.loadPlans,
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
              if (controller.displayedPlans.isEmpty) {
                return EmptyStateWidget(
                  message: AppStrings.noPlansEmpty,
                  actionLabel: 'ثبت اولین طرح قسطی',
                  onAction: onAddPlan,
                );
              }
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(
                  top: 4,
                  bottom: 88,
                ),
                itemCount: controller.displayedPlans.length,
                separatorBuilder: (_, _) =>
                    const UiSpace.vertical(space: Space.s8),
                itemBuilder: (_, index) {
                  final summary = controller.displayedPlans[index];
                  return InstallmentPlanCardWidget(
                    summary: summary,
                    onTap: () {
                      final id = summary.plan.id;
                      if (id != null) onOpenPlanDetail(id);
                    },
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

class _SummaryBannerWidget extends StatelessWidget {
  final InstallmentsController controller;

  const _SummaryBannerWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final pct = (controller.overallProgress.value * 100).round();
      final pctFa = '${JalaliDateUtils.toPersianDigits('$pct')}٪';
      final overdueCount = controller.overduePlansCount.value;
      final bankCount = controller.bankPlansCount.value;
      final nonBankCount = controller.nonBankPlansCount.value;
      final storeCount = controller.storeBnplPlansCount.value;
      final totalPlans = controller.totalPlansCount.value;
      final activePlans = controller.activePlansCount.value;
      final paidInst = controller.paidInstallmentsCount.value;
      final totalInst = controller.totalInstallmentsCount.value;
      final receivedLoan = controller.totalReceivedLoanAmount.value;

      final breakdownParts = <String>[
        'بانکی ${JalaliDateUtils.toPersianDigits('$bankCount')}',
        'غیربانکی ${JalaliDateUtils.toPersianDigits('$nonBankCount')}',
        'خرید قسطی ${JalaliDateUtils.toPersianDigits('$storeCount')}',
      ];

      final plansSummaryText = totalPlans == 0
          ? '۰ طرح'
          : activePlans == totalPlans
              ? '${JalaliDateUtils.toPersianDigits('$totalPlans')} طرح فعال'
              : '${JalaliDateUtils.toPersianDigits('$totalPlans')} طرح (${JalaliDateUtils.toPersianDigits('$activePlans')} فعال)';

      return UiCard.medium(
        color: BgColor.primaryLight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top aligned row: Total Remaining Debt + Overdue badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.tiny(
                        text: 'جمع کل مانده اقساط',
                        color: ContentColor.second,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: UiText.t3(
                          text: controller.formatAmount(
                            controller.totalRemainingDebt.value,
                          ),
                          color: ContentColor.primary,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: overdueCount > 0
                        ? BgColor.dangerLight
                        : BgColor.successLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: UiText.tiny(
                    text: overdueCount > 0
                        ? '${JalaliDateUtils.toPersianDigits('$overdueCount')} طرح معوق'
                        : 'بدون معوقه',
                    color: overdueCount > 0
                        ? ContentColor.danger
                        : ContentColor.success,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
            const UiSpace.vertical(space: Space.s8),
            // Flat borderless 2-column aligned KPI strip
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: BgColor.second.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(10),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _BannerStatCellWidget(
                        label: 'مبلغ وام‌های دریافتی',
                        value: receivedLoan > 0
                            ? controller.formatAmount(receivedLoan)
                            : 'ثبت نشده',
                        muted: receivedLoan <= 0,
                      ),
                    ),
                    Container(
                      width: 1,
                      margin: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                      ),
                      color: BorderColor.first.withValues(alpha: 0.6),
                    ),
                    Expanded(
                      child: _BannerStatCellWidget(
                        label: 'تعداد طرح‌ها',
                        value: plansSummaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const UiSpace.vertical(space: Space.s8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: controller.overallProgress.value,
                minHeight: 6,
                backgroundColor: BgColor.second,
                valueColor: AlwaysStoppedAnimation<Color>(
                  overdueCount > 0 ? ContentColor.danger : ContentColor.primary,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: UiText.tiny(
                    text:
                        'اقساط پرداخت‌شده: ${JalaliDateUtils.toPersianDigits('$paidInst')} از ${JalaliDateUtils.toPersianDigits('$totalInst')}',
                    color: ContentColor.second,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                UiText.tiny(
                  text: 'بازپرداخت $pctFa',
                  color: overdueCount > 0
                      ? ContentColor.danger
                      : ContentColor.primary,
                  maxLines: 1,
                ),
              ],
            ),
            if (bankCount > 0 || nonBankCount > 0 || storeCount > 0) ...[
              const SizedBox(height: 4),
              UiText.tiny(
                text: breakdownParts.join('  •  '),
                color: ContentColor.second,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _BannerStatCellWidget extends StatelessWidget {
  final String label;
  final String value;
  final bool muted;

  const _BannerStatCellWidget({
    required this.label,
    required this.value,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        UiText.tiny(
          text: label,
          color: ContentColor.second,
          maxLines: 1,
          textOverflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: UiText.caption(
            text: value,
            color: muted ? ContentColor.second : ContentColor.first,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}
