import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/services/backup_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/dashboard/presentation/widgets/backup_settings_sheet_widget.dart';
import 'package:paapp/features/dashboard/presentation/widgets/dashboard_sections_widget.dart';
import 'package:paapp/features/dashboard/presentation/widgets/reminder_diagnostics_sheet_widget.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class DashboardScreen extends GetView<DashboardController> {
  final bool isRootTab;

  const DashboardScreen({super.key, this.isRootTab = true});

  MainNavigationController? get _mainNav =>
      Get.isRegistered<MainNavigationController>()
          ? Get.find<MainNavigationController>()
          : null;

  void _openAccounts() {
    final nav = _mainNav;
    if (nav != null) {
      nav.goToAccounts();
    } else {
      Get.toNamed(AppRoutes.accounts);
    }
  }

  void _openInstallments({
    InstallmentPlanFilter? filter,
    int subTabIndex = 0,
    RecurringBillFilter? billFilter,
    ChequeFilter? chequeFilter,
  }) {
    final nav = _mainNav;
    if (nav != null) {
      nav.goToInstallments(
        filter: filter,
        subTabIndex: subTabIndex,
        billFilter: billFilter,
        chequeFilter: chequeFilter,
      );
    } else {
      Get.toNamed(AppRoutes.installments);
    }
  }

  void _openPersons() {
    final nav = _mainNav;
    if (nav != null) {
      nav.goToPersons();
    } else {
      Get.toNamed(AppRoutes.persons);
    }
  }

  Future<void> _openPersonDetail(int personId) async {
    await Get.toNamed(AppRoutes.personDetail, arguments: personId);
    await controller.loadSummary();
  }

  Future<void> _openAddInstallment() async {
    final created = await Get.toNamed(AppRoutes.addInstallmentPlan);
    if (created == true) {
      await controller.loadSummary();
      if (Get.isRegistered<InstallmentsController>()) {
        await Get.find<InstallmentsController>().loadPlans();
      }
    }
  }

  Future<void> _openPlanDetail(int planId) async {
    await Get.toNamed(AppRoutes.installmentPlanDetail, arguments: planId);
    await controller.loadSummary();
    if (Get.isRegistered<InstallmentsController>()) {
      await Get.find<InstallmentsController>().loadPlans();
    }
  }

  Future<void> _openBillDetail(int billId) async {
    await Get.toNamed(AppRoutes.recurringBillDetail, arguments: billId);
    await controller.loadSummary();
  }

  Future<void> _triggerQuickSync() async {
    final ok = await controller.syncAccountsFromSms();
    if (ok) {
      UiSnackBar.showSuccess(AppStrings.accountUpdateSuccess, delay: 180);
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayLabel = JalaliDateUtils.formatFull(
      JalaliDateUtils.nowEpochUtc(),
    );

    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          showLeading: false,
          widget: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              UiText.t3(
                text: AppStrings.appName,
                color: ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
              UiText.caption(
                text: todayLabel,
                color: ContentColor.second,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => showBackupSettingsSheet(
                context: context,
                backupService: Get.isRegistered<BackupService>()
                    ? Get.find<BackupService>()
                    : null,
                onAfterRestore: controller.loadSummary,
              ),
              tooltip: AppStrings.backupTooltip,
              icon: Icon(
                Icons.cloud_upload_outlined,
                color: IconColor.first,
              ),
            ),
            if (controller.notificationService == null)
              IconButton(
                onPressed: () => showReminderDiagnosticsSheet(
                  context: context,
                  notificationService: null,
                  onSyncAllReminders: controller.syncAllReminders,
                ),
                tooltip: AppStrings.remindersDiagnosticsTooltip,
                icon: Icon(
                  Icons.notifications_active_outlined,
                  color: IconColor.first,
                ),
              )
            else
              Obx(
                () => IconButton(
                  onPressed: () => showReminderDiagnosticsSheet(
                    context: context,
                    notificationService: controller.notificationService,
                    onSyncAllReminders: controller.syncAllReminders,
                  ),
                  tooltip: AppStrings.remindersDiagnosticsTooltip,
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        controller.hasReminderAttention
                            ? Icons.notifications_off_outlined
                            : Icons.notifications_active_outlined,
                        color: controller.hasReminderAttention
                            ? IconColor.warning
                            : IconColor.first,
                      ),
                      if (controller.hasReminderAttention)
                        PositionedDirectional(
                          top: -1,
                          end: -1,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: BgColor.danger,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Obx(
              () => IconButton(
                onPressed: controller.togglePrivacyMode,
                tooltip: AppStrings.togglePrivacyModeTooltip,
                icon: Icon(
                  controller.isPrivacyMode
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: IconColor.first,
                ),
              ),
            ),
            Obx(
              () => IconButton(
                onPressed: controller.toggleTheme,
                tooltip: AppStrings.toggleThemeTooltip,
                icon: Icon(
                  controller.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  color: IconColor.first,
                ),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => controller.loadSummary(syncSmsFirst: true),
          child: UiContentArea(
            hasScroll: true,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsetsDirectional.only(top: 12, bottom: 28),
              children: [
                Obx(() {
                  if (controller.isLoading.value &&
                      controller.summary.value.totalBalance == 0 &&
                      controller.summary.value.upcomingInstallments.isEmpty &&
                      controller.summary.value.upcomingBills.isEmpty &&
                      controller.summary.value.upcomingCheques.isEmpty &&
                      controller.summary.value.upcomingPersonDebts.isEmpty) {
                    return Padding(
                      padding: const EdgeInsetsDirectional.all(24),
                      child: Center(child: UiLoading.medium()),
                    );
                  }
                  final error = controller.errorMessage.value;
                  if (error != null) {
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 12),
                      child: UiMessageBox.ghost(
                        type: MessageBoxType.error,
                        title: AppStrings.unexpectedError,
                        content: error,
                      ),
                    );
                  }

                  final data = controller.summary.value;
                  // Subscribe this Obx to privacy mode so all formatted amounts
                  // mask/unmask immediately when toggled from the AppBar.
                  final _ = controller.isPrivacyMode;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Balance & Monthly Safe-to-Spend Summary
                      HeroSafeToSpendCardWidget(
                        summary: data,
                        formatAmount: (v) => controller.formatAmount(v),
                        onTapAccounts: _openAccounts,
                        onTapObligations: () => _openInstallments(
                          subTabIndex: 0,
                          filter: InstallmentPlanFilter.all,
                        ),
                      ),
                      if (data.chequeCoverageWarnings.isNotEmpty ||
                          data.totalOverdueCount > 0) ...[
                        const UiSpace.vertical(space: Space.s12),
                        DashboardAlertsStripWidget(
                          chequeWarnings: data.chequeCoverageWarnings,
                          overdueCount: data.totalOverdueCount,
                          overdueAmount: data.totalOverdueAmount,
                          formatAmount: (v) => controller.formatAmount(v),
                          onTapChequeWarning: () => _openInstallments(
                            subTabIndex: 2,
                            chequeFilter: ChequeFilter.pending,
                          ),
                          onTapOverdue: () {
                            if (data.overdueCount == 0 &&
                                data.overdueBillsCount == 0 &&
                                data.overdueChequesCount > 0) {
                              _openInstallments(
                                subTabIndex: 2,
                                chequeFilter: ChequeFilter.pending,
                              );
                            } else if (data.overdueCount == 0 &&
                                data.overdueBillsCount > 0) {
                              _openInstallments(
                                subTabIndex: 1,
                                billFilter: RecurringBillFilter.overdue,
                              );
                            } else {
                              _openInstallments(
                                filter: InstallmentPlanFilter.overdue,
                                subTabIndex: 0,
                              );
                            }
                          },
                        ),
                      ],
                      // 2. Quick Actions
                      const UiSpace.vertical(space: Space.s20),
                      UiText.t4(
                        text: AppStrings.quickActionsTitle,
                        color: ContentColor.second,
                      ),
                      const UiSpace.vertical(space: Space.s8),
                      QuickActionsRowWidget(
                        onAddInstallment: _openAddInstallment,
                        onSyncSms: controller.canSyncSms
                            ? _triggerQuickSync
                            : _openAccounts,
                        isSyncingSms: controller.isSyncingSms.value,
                        onOpenAccounts: _openAccounts,
                        onOpenPersons: _openPersons,
                      ),
                      // 3. Nearest Upcoming Payments (Installments, Cheques, Debts, Bills)
                      const UiSpace.vertical(space: Space.s20),
                      UnifiedUpcomingPaymentsSectionWidget(
                        summary: data,
                        formatAmount: (v) => controller.formatAmount(v),
                        onTapPlan: _openPlanDetail,
                        onTapCheques: () => _openInstallments(
                          subTabIndex: 2,
                          chequeFilter: ChequeFilter.pending,
                        ),
                        onTapPerson: _openPersonDetail,
                        onTapPersonsList: _openPersons,
                        onTapBill: _openBillDetail,
                        onSeeAllInstallments: () => _openInstallments(
                          subTabIndex: 0,
                          filter: InstallmentPlanFilter.all,
                        ),
                        onSeeAllBills: () => _openInstallments(subTabIndex: 1),
                      ),
                      // 4. Compact Reports & Balance Summary (expandable)
                      const UiSpace.vertical(space: Space.s20),
                      CompactReportsSummaryCardWidget(
                        summary: data,
                        formatAmount: (v) => controller.formatAmount(v),
                        onTapAccounts: _openAccounts,
                        onTapInstallments: () => _openInstallments(
                          subTabIndex: 0,
                          filter: InstallmentPlanFilter.all,
                        ),
                        onTapCheques: () => _openInstallments(
                          subTabIndex: 2,
                          chequeFilter: ChequeFilter.pending,
                        ),
                        onTapPersons: _openPersons,
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
