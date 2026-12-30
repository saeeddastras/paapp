import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/attachments_section_widget.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/presentation/controllers/plan_detail_controller.dart';
import 'package:paapp/features/installments/presentation/utils/installment_category_ui.dart';
import 'package:paapp/features/installments/presentation/widgets/early_settlement_sheet_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/edit_installment_sheet_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/installment_payment_sheet_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/installment_row_card_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/serial_cheques_sheet_widget.dart';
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

class PlanDetailScreen extends GetView<PlanDetailController> {
  const PlanDetailScreen({super.key});

  Future<void> _handlePaymentOrHistory(
    BuildContext context,
    InstallmentEntity installment,
    InstallmentPlanSummaryEntity summary,
  ) async {
    final id = installment.id;
    if (id == null) return;
    if (summary.plan.isCancelled && !installment.isSettled) {
      UiSnackBar.showInfo(
        'این طرح لغو شده است؛ برای ثبت پرداخت ابتدا طرح را به جریان برگردانید.',
        delay: 180,
      );
      return;
    }
    final action = await showInstallmentPaymentSheet(
      context: context,
      installment: installment,
      existingPayments: controller.paymentsFor(id),
      activeAccounts: controller.activeAccounts,
      imageStorageService: Get.find<ImageStorageService>(),
      initialAccountId: summary.plan.defaultAccountId,
    );
    if (action == null) return;

    switch (action) {
      case SubmitInstallmentPaymentAction():
        final linkedCheque = controller.chequeForInstallment(id);
        final res = await controller.payInstallment(
          installmentId: id,
          amount: action.amount,
          paidDateEpoch: action.paidDateEpoch,
          accountId: action.accountId,
          trackingCode: action.trackingCode,
          localReceiptSourcePath: action.localReceiptSourcePath,
          note: action.note,
        );
        switch (res) {
          case Success():
            UiSnackBar.showSuccess(AppStrings.paymentSuccess, delay: 180);
            if (context.mounted &&
                linkedCheque != null &&
                linkedCheque.id != null &&
                (linkedCheque.status.isPending ||
                    linkedCheque.status.isBounced)) {
              final updatedList = controller.planSummary.value?.installments;
              final updatedInst = updatedList?.firstWhereOrNull(
                (i) => i.id == id,
              );
              if (updatedInst?.isSettled == true) {
                await _promptReturnLinkedCheque(context, linkedCheque);
              }
            }
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      case RollbackInstallmentPaymentAction(:final paymentId):
        if (!context.mounted) return;
        _confirmRollback(context, paymentId);
    }
  }

  Future<void> _promptReturnLinkedCheque(
    BuildContext context,
    ChequeEntity cheque,
  ) async {
    final chequeRef = (cheque.sayadiId != null && cheque.sayadiId!.isNotEmpty)
        ? 'صیادی ${JalaliDateUtils.toPersianDigits(cheque.sayadiId!)}'
        : cheque.bankName;
    await _showConfirmDialog(
      context: context,
      title: 'استرداد / ابطال چک متصل',
      message:
          'این قسط به‌صورت دستی تسویه شد، اما چک $chequeRef هنوز در وضعیت «${cheque.status.label}» است. آیا چک پس گرفته شده یا باطل شود؟',
      confirmLabel: AppStrings.chequeReturnAction,
      confirmColor: BgColor.primary,
      onConfirm: () async {
        final res = await controller.returnLinkedCheque(cheque.id!);
        switch (res) {
          case Success():
            UiSnackBar.showSuccess(AppStrings.chequeReturnSuccess, delay: 180);
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      },
    );
  }

  Future<void> _showConfirmDialog({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    Color? confirmColor,
    required Future<void> Function() onConfirm,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(text: title, color: ContentColor.first),
        content: UiText.subtitle(text: message, color: ContentColor.second),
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
                  backgroundColor: confirmColor ?? BgColor.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    await onConfirm();
                  },
                  child: UiText.t4(
                    text: confirmLabel,
                    color: confirmColor == null
                        ? ContentColor.onDanger
                        : ContentColor.onPrimary,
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

  void _confirmRollback(BuildContext context, int paymentId) {
    _showConfirmDialog(
      context: context,
      title: AppStrings.rollbackPayment,
      message: AppStrings.rollbackPaymentConfirm,
      confirmLabel: AppStrings.confirm,
      onConfirm: () async {
        final res = await controller.rollbackPayment(paymentId);
        switch (res) {
          case Success():
            UiSnackBar.showSuccess(AppStrings.rollbackSuccess, delay: 180);
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      },
    );
  }

  Future<void> _handleEditInstallment(
    BuildContext context,
    InstallmentEntity installment,
    InstallmentPlanSummaryEntity summary,
  ) async {
    final id = installment.id;
    if (id == null) return;
    final showSayadiField = summary.plan.isChequeBased ||
        (installment.chequeSayadiId?.trim().isNotEmpty ?? false);
    final payload = await showEditInstallmentSheet(
      context: context,
      installment: installment,
      showSayadiField: showSayadiField,
    );
    if (payload == null) return;

    final res = await controller.updateInstallmentAmount(
      installmentId: id,
      newAmount: payload.newAmount,
      applyToFollowingUnpaid: payload.applyToFollowingUnpaid,
      chequeSayadiId: payload.chequeSayadiId,
      note: payload.note,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('قسط با موفقیت ویرایش شد', delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _handleEditPlan() async {
    final summary = controller.planSummary.value;
    if (summary == null) return;
    final res = await Get.toNamed(
      AppRoutes.addInstallmentPlan,
      arguments: summary,
    );
    if (res == true) {
      await controller.loadDetail();
    }
  }

  Future<void> _handleSerialCheques(
    BuildContext context,
    InstallmentPlanSummaryEntity summary,
  ) async {
    final items = summary.installments
        .where((inst) => inst.id != null)
        .map(
          (inst) => SerialChequeEntryItem(
            keyId: inst.id!,
            installmentNumber: inst.installmentNumber,
            amount: inst.amount,
            dueDateEpoch: inst.dueDate,
            isSettled: inst.isSettled,
            initialSayadiId: inst.chequeSayadiId,
          ),
        )
        .toList(growable: false);
    if (items.isEmpty) return;

    final result = await showSerialChequesSheet(
      context: context,
      items: items,
    );
    if (result == null) return;

    final res = await controller.batchUpdateSayadiIds(result);
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(
          AppStrings.serialChequesUpdatedSuccess,
          delay: 180,
        );
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  void _confirmToggleCancelPlan(
    BuildContext context,
    InstallmentPlanSummaryEntity summary,
  ) {
    final willCancel = !summary.plan.isCancelled;
    if (willCancel) {
      _showConfirmDialog(
        context: context,
        title: AppStrings.cancelPlanAction,
        message: AppStrings.cancelPlanConfirm,
        confirmLabel: AppStrings.confirm,
        confirmColor: BgColor.warning,
        onConfirm: () async {
          final res = await controller.toggleCancelPlan(true);
          switch (res) {
            case Success():
              UiSnackBar.showSuccess(
                AppStrings.planCancelledSuccess,
                delay: 180,
              );
            case Err(:final failure):
              UiSnackBar.showFailure(failure.message, delay: 180);
          }
        },
      );
    } else {
      controller.toggleCancelPlan(false).then((res) {
        switch (res) {
          case Success():
            UiSnackBar.showSuccess(
              AppStrings.planRestoredSuccess,
              delay: 180,
            );
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      });
    }
  }

  Future<void> _handleEarlySettlement(
    BuildContext context,
    InstallmentPlanSummaryEntity summary,
  ) async {
    final payload = await showEarlySettlementSheet(
      context: context,
      totalRemaining: summary.totalRemaining,
      activeAccounts: controller.activeAccounts,
      initialAccountId: summary.plan.defaultAccountId,
      discountLabel: summary.plan.category.discountLabel,
    );
    if (payload == null) return;

    final res = await controller.earlySettlePlan(
      discountAmount: payload.discountAmount,
      paidDateEpoch: payload.paidDateEpoch,
      accountId: payload.accountId,
      trackingCode: payload.trackingCode,
      note: payload.note,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.earlySettlementSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  void _confirmUndoEarlySettlement(BuildContext context) {
    _showConfirmDialog(
      context: context,
      title: AppStrings.undoEarlySettlement,
      message:
          'با لغو تسویه زودهنگام، اقساط تسویه‌شده در این فرآیند به حالت قبل بازگشته و تراکنش بانکی متصل حذف می‌شود. ادامه می‌دهید؟',
      confirmLabel: AppStrings.confirm,
      onConfirm: () async {
        final res = await controller.undoEarlySettlement();
        switch (res) {
          case Success():
            UiSnackBar.showSuccess(
              AppStrings.undoEarlySettlementSuccess,
              delay: 180,
            );
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      },
    );
  }

  void _confirmDeletePlan(BuildContext context) {
    _showConfirmDialog(
      context: context,
      title: AppStrings.deletePlanTitle,
      message: AppStrings.deletePlanConfirm,
      confirmLabel: AppStrings.delete,
      onConfirm: () async {
        final res = await controller.deletePlan();
        switch (res) {
          case Success():
            Get.back();
            UiSnackBar.showSuccess('طرح قسطی حذف شد', delay: 180);
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      },
    );
  }

  Future<void> _handleExportPdf() async {
    final res = await controller.exportPdfReport();
    if (res case Err(:final failure)) {
      UiSnackBar.showFailure(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: AppStrings.planDetailTitle,
          actions: [
            IconButton(
              onPressed: _handleEditPlan,
              tooltip: AppStrings.edit,
              icon: Icon(Icons.edit_outlined, color: IconColor.first),
            ),
            Obx(() {
              final summary = controller.planSummary.value;
              final isCheque = summary?.plan.isChequeBased ?? false;
              final isCancelled = summary?.plan.isCancelled ?? false;
              return PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: IconColor.first),
                color: BgColor.second,
                onSelected: (value) {
                  if (value == 'batch_sayadi' && summary != null) {
                    _handleSerialCheques(context, summary);
                  } else if (value == 'pdf') {
                    _handleExportPdf();
                  } else if (value == 'toggle_cancel' && summary != null) {
                    _confirmToggleCancelPlan(context, summary);
                  } else if (value == 'delete') {
                    _confirmDeletePlan(context);
                  }
                },
                itemBuilder: (_) => [
                  if (isCheque)
                    PopupMenuItem<String>(
                      value: 'batch_sayadi',
                      child: Row(
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            size: 18,
                            color: IconColor.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: UiText.subtitle(
                              text: AppStrings.serialChequesButton,
                              color: ContentColor.first,
                              maxLines: 1,
                              textOverflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  PopupMenuItem<String>(
                    value: 'pdf',
                    child: Row(
                      children: [
                        Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 18,
                          color: IconColor.first,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: UiText.subtitle(
                            text: AppStrings.exportPdfReport,
                            color: ContentColor.first,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (summary != null)
                    PopupMenuItem<String>(
                      value: 'toggle_cancel',
                      child: Row(
                        children: [
                          Icon(
                            isCancelled
                                ? Icons.restore_rounded
                                : Icons.cancel_outlined,
                            size: 18,
                            color: isCancelled
                                ? IconColor.success
                                : IconColor.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: UiText.subtitle(
                              text: isCancelled
                                  ? AppStrings.restorePlanAction
                                  : AppStrings.cancelPlanAction,
                              color: ContentColor.first,
                              maxLines: 1,
                              textOverflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: IconColor.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: UiText.subtitle(
                            text: AppStrings.deletePlanTitle,
                            color: ContentColor.danger,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
        body: UiContentArea(
          hasScroll: true,
          child: Obx(() {
            if (controller.isLoading.value &&
                controller.planSummary.value == null) {
              return Center(child: UiLoading.medium());
            }
            final error = controller.errorMessage.value;
            if (error != null && controller.planSummary.value == null) {
              return Center(
                child: UiMessageBox.ghost(
                  type: MessageBoxType.error,
                  title: AppStrings.unexpectedError,
                  content: error,
                ),
              );
            }
            final summary = controller.planSummary.value;
            if (summary == null) {
              return const EmptyStateWidget(
                message: AppStrings.emptyStateDefault,
              );
            }

            final linkedPerson = controller.linkedPersonName.value;
            final defaultAccTitle =
                controller.accountTitleFor(summary.plan.defaultAccountId);
            final selectedTab = controller.selectedScheduleTab.value;
            final unpaidInstallments = summary.installments
                .where((i) => !i.isSettled)
                .toList(growable: false);
            final paidInstallments = summary.installments
                .where((i) => i.isSettled)
                .toList(growable: false);
            final visibleInstallments =
                selectedTab == 1 ? paidInstallments : unpaidInstallments;
            final paidFa = JalaliDateUtils.toPersianDigits(
              '${paidInstallments.length}',
            );
            final totalFa = JalaliDateUtils.toPersianDigits(
              '${summary.totalCount}',
            );

            return RefreshIndicator(
              onRefresh: controller.loadDetail,
              child: ListView(
                padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
                children: [
                  _PlanHeaderCardWidget(
                    summary: summary,
                    linkedPersonName: linkedPerson,
                    defaultAccountTitle: defaultAccTitle,
                    onEarlySettle: () =>
                        _handleEarlySettlement(context, summary),
                    onUndoEarlySettle: () =>
                        _confirmUndoEarlySettlement(context),
                    onExportPdf: _handleExportPdf,
                    onSerialCheques: () =>
                        _handleSerialCheques(context, summary),
                    onRestorePlan: () =>
                        _confirmToggleCancelPlan(context, summary),
                  ),
                  const UiSpace.vertical(space: Space.s12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      UiText.t3(
                        text: 'جدول اقساط',
                        color: ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: BgColor.successLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: UiText.tiny(
                          text: 'پرداخت‌شده: $paidFa از $totalFa قسط',
                          color: ContentColor.success,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  if (summary.installments.isEmpty)
                    const EmptyStateWidget(
                      message: AppStrings.installmentsListEmpty,
                    )
                  else ...[
                    _ScheduleFilterTabsWidget(
                      selectedIndex: selectedTab,
                      unpaidCount: unpaidInstallments.length,
                      paidCount: paidInstallments.length,
                      onSelect: controller.setScheduleTab,
                    ),
                    const UiSpace.vertical(space: Space.s10),
                    if (visibleInstallments.isEmpty)
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 12,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: selectedTab == 0
                              ? BgColor.successLight
                              : BgColor.third,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selectedTab == 0
                                  ? Icons.task_alt_rounded
                                  : Icons.schedule_rounded,
                              size: 18,
                              color: selectedTab == 0
                                  ? IconColor.success
                                  : IconColor.second,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: UiText.caption(
                                text: selectedTab == 0
                                    ? 'همه اقساط این طرح پرداخت شده‌اند.'
                                    : 'هنوز قسطی پرداخت نشده است.',
                                color: selectedTab == 0
                                    ? ContentColor.success
                                    : ContentColor.second,
                                maxLines: 2,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...visibleInstallments.map((inst) {
                        final instId = inst.id ?? 0;
                        final showCheque = summary.plan.isChequeBased ||
                            (inst.chequeSayadiId?.trim().isNotEmpty ?? false);
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(bottom: 8),
                          child: InstallmentRowCardWidget(
                            installment: inst,
                            annualPenaltyRate:
                                summary.plan.effectiveSupportsPenalty
                                    ? summary.plan.penaltyRate
                                    : null,
                            hasReceipt: controller.hasReceiptFor(instId),
                            paymentsCount:
                                controller.paymentsFor(instId).length,
                            showChequeStatus: showCheque,
                            linkedCheque:
                                controller.chequeForInstallment(instId),
                            onPayOrHistory: () => _handlePaymentOrHistory(
                              context,
                              inst,
                              summary,
                            ),
                            onEdit: () =>
                                _handleEditInstallment(context, inst, summary),
                          ),
                        );
                      }),
                  ],
                  const UiSpace.vertical(space: Space.s12),
                  AttachmentsSectionWidget(
                    attachments: controller.attachments.toList(),
                    imageStorageService: Get.find<ImageStorageService>(),
                    isSubmitting: controller.isSubmitting.value,
                    onAddAttachment: (kind, title, sourcePath) async {
                      final res = await controller.addAttachment(
                        kind: kind,
                        title: title,
                        localSourcePath: sourcePath,
                      );
                      if (res case Err(:final failure)) {
                        UiSnackBar.showFailure(failure.message, delay: 150);
                      } else {
                        UiSnackBar.showSuccess('سند با موفقیت پیوست شد', delay: 150);
                      }
                    },
                    onDeleteAttachment: (attachmentId) async {
                      final res = await controller.deleteAttachment(attachmentId);
                      if (res case Err(:final failure)) {
                        UiSnackBar.showFailure(failure.message, delay: 150);
                      } else {
                        UiSnackBar.showSuccess('سند حذف شد', delay: 150);
                      }
                    },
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

class _PlanHeaderCardWidget extends StatelessWidget {
  final InstallmentPlanSummaryEntity summary;
  final String? linkedPersonName;
  final String? defaultAccountTitle;
  final VoidCallback onEarlySettle;
  final VoidCallback onUndoEarlySettle;
  final VoidCallback onExportPdf;
  final VoidCallback onSerialCheques;
  final VoidCallback onRestorePlan;

  const _PlanHeaderCardWidget({
    required this.summary,
    this.linkedPersonName,
    this.defaultAccountTitle,
    required this.onEarlySettle,
    required this.onUndoEarlySettle,
    required this.onExportPdf,
    required this.onSerialCheques,
    required this.onRestorePlan,
  });

  @override
  Widget build(BuildContext context) {
    final plan = summary.plan;
    final today = JalaliDateUtils.todayJalali();
    final endEpoch = summary.lastDueDateEpoch;
    final overdueCount = summary.overdueCountAt(today);
    final nextOpen = summary.nextOpenInstallment;

    final paidFa = JalaliDateUtils.toPersianDigits('${summary.paidCount}');
    final totalFa = JalaliDateUtils.toPersianDigits('${summary.totalCount}');
    final percentInt = (summary.progress * 100).round();
    final percentFa = JalaliDateUtils.toPersianDigits('$percentInt');

    final progressColor = plan.isCancelled
        ? ContentColor.second
        : summary.isAllSettled
            ? ContentColor.success
            : overdueCount > 0
                ? ContentColor.danger
                : ContentColor.primary;

    final statusLabel = plan.isCancelled
        ? InstallmentPlanStatus.cancelled.label
        : summary.isAllSettled
            ? AppStrings.filterCompleted
            : overdueCount > 0
                ? '${JalaliDateUtils.toPersianDigits('$overdueCount')} معوق'
                : 'در جریان';
    final statusBgColor = plan.isCancelled
        ? BgColor.third
        : summary.isAllSettled
            ? BgColor.successLight
            : overdueCount > 0
                ? BgColor.dangerLight
                : BgColor.primaryLight;
    final statusTextColor = plan.isCancelled
        ? ContentColor.second
        : summary.isAllSettled
            ? ContentColor.success
            : overdueCount > 0
                ? ContentColor.danger
                : ContentColor.primary;

    final hasRefCode = plan.effectiveSupportsReferenceCode &&
        plan.referenceCode != null &&
        plan.referenceCode!.trim().isNotEmpty;
    final guarantees = plan.effectiveGuarantees;
    final hasPrimaryAction =
        !plan.isCancelled && (!summary.isAllSettled || summary.hasEarlySettlement);

    // Optional financing metric items
    final extraMetrics = <Widget>[
      if (plan.principalAmount != null)
        _PlanMetricBoxWidget(
          icon: Icons.payments_outlined,
          iconColor: IconColor.primary,
          label: plan.category.principalLabel,
          value: CurrencyFormatter.format(plan.principalAmount!),
        ),
      if (plan.downPayment != null && plan.downPayment! > 0)
        _PlanMetricBoxWidget(
          icon: Icons.south_west_rounded,
          iconColor: IconColor.info,
          label: AppStrings.downPaymentLabel,
          value: CurrencyFormatter.format(plan.downPayment!),
          valueColor: ContentColor.info,
        ),
      if (plan.upfrontFee != null && plan.upfrontFee! > 0)
        _PlanMetricBoxWidget(
          icon: Icons.receipt_outlined,
          iconColor: IconColor.warning,
          label: AppStrings.upfrontFeeLabel,
          value: CurrencyFormatter.format(plan.upfrontFee!),
          valueColor: ContentColor.warning,
        ),
      if (plan.interestRate != null)
        _PlanMetricBoxWidget(
          icon: Icons.percent_rounded,
          iconColor: IconColor.second,
          label: AppStrings.interestRateLabel,
          value:
              '${JalaliDateUtils.toPersianDigits(plan.interestRate!.toString())}٪',
        ),
      if (plan.realFinancingCost != null)
        _PlanMetricBoxWidget(
          icon: Icons.analytics_outlined,
          iconColor: plan.realFinancingCost! > 0
              ? IconColor.warning
              : IconColor.success,
          label: 'بهای تمام‌شده اعتبار',
          value: CurrencyFormatter.format(plan.realFinancingCost!),
          valueColor: plan.realFinancingCost! > 0
              ? ContentColor.warning
              : ContentColor.success,
        ),
      if (plan.disbursementDate != null)
        _PlanMetricBoxWidget(
          icon: Icons.calendar_today_outlined,
          iconColor: IconColor.second,
          label: AppStrings.disbursementDateLabel,
          value: JalaliDateUtils.formatEpoch(plan.disbursementDate!),
        ),
    ];

    return UiCard.large(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1) Identity & Status Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: InstallmentCategoryUi.bgColor(plan.category),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  InstallmentCategoryUi.iconFor(
                    category: plan.category,
                    subType: plan.effectiveSubType,
                  ),
                  color: InstallmentCategoryUi.iconColor(plan.category),
                  size: 22,
                ),
              ),
              const UiSpace.horizontal(space: Space.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t3(
                      text: plan.title,
                      color: ContentColor.first,
                      maxLines: 2,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const UiSpace.vertical(space: Space.s2),
                    UiText.caption(
                      text: '${plan.providerName} • ${plan.category.label}',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              _HeaderStatusBadgeWidget(
                text: statusLabel,
                bgColor: statusBgColor,
                textColor: statusTextColor,
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _PlanMetaChipWidget(
                icon: Icons.category_outlined,
                text: plan.effectiveSubType.label,
              ),
              _PlanMetaChipWidget(
                icon: InstallmentCategoryUi.paymentMethodIcon(plan.paymentMethod),
                text: plan.paymentMethod.label,
                bgColor: plan.isSalaryDeduction ? BgColor.infoLight : null,
                textColor:
                    plan.isSalaryDeduction ? ContentColor.info : null,
                iconColor: plan.isSalaryDeduction ? IconColor.info : null,
              ),
              if (plan.hasLoanDeposit)
                _PlanMetaChipWidget(
                  icon: Icons.account_balance_wallet_outlined,
                  text: 'اصل وام به حساب واریز شده',
                  bgColor: BgColor.successLight,
                  textColor: ContentColor.success,
                  iconColor: IconColor.success,
                ),
            ],
          ),

          // Cancelled banner
          if (plan.isCancelled) ...[
            const UiSpace.vertical(space: Space.s10),
            Container(
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: BgColor.warningLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: IconColor.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UiText.caption(
                      text:
                          'این طرح لغو شده است و اقساط باز آن در بدهی کل و یادآورها محاسبه نمی‌شود.',
                      color: ContentColor.warning,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const UiSpace.vertical(space: Space.s12),

          // 2) Hero Remaining Balance & Progress Section
          Container(
            padding: const EdgeInsetsDirectional.all(12),
            decoration: BoxDecoration(
              color: BgColor.third,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiText.caption(
                            text: AppStrings.remainingTotal,
                            color: ContentColor.second,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                          const UiSpace.vertical(space: Space.s2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: UiText.t2(
                              text: CurrencyFormatter.format(
                                summary.totalRemaining,
                              ),
                              color: plan.isCancelled
                                  ? ContentColor.second
                                  : summary.isAllSettled
                                      ? ContentColor.success
                                      : ContentColor.primary,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        UiText.caption(
                          text: '$paidFa از $totalFa قسط',
                          color: ContentColor.first,
                          maxLines: 1,
                        ),
                        const SizedBox(height: 3),
                        UiText.caption(
                          text: '$percentFa٪ تکمیل',
                          color: progressColor,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ],
                ),
                const UiSpace.vertical(space: Space.s8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: summary.progress,
                    minHeight: 8,
                    backgroundColor: BgColor.second,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                  ),
                ),
              ],
            ),
          ),
          const UiSpace.vertical(space: Space.s10),

          // 3) Balanced 2x2 Financial & Schedule Grid
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PlanMetricBoxWidget(
                    icon: Icons.account_balance_wallet_outlined,
                    iconColor: IconColor.second,
                    label: AppStrings.totalPlanAmount,
                    value: CurrencyFormatter.format(plan.totalAmount),
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: _PlanMetricBoxWidget(
                    icon: Icons.check_circle_outline_rounded,
                    iconColor: IconColor.success,
                    label: AppStrings.paidSoFar,
                    value: CurrencyFormatter.format(summary.totalPaid),
                    valueColor: ContentColor.success,
                  ),
                ),
              ],
            ),
          ),
          const UiSpace.vertical(space: Space.s8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PlanMetricBoxWidget(
                    icon: Icons.event_outlined,
                    iconColor: IconColor.second,
                    label: AppStrings.endDateLabel,
                    value: endEpoch != null
                        ? JalaliDateUtils.formatEpoch(endEpoch)
                        : '—',
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: summary.totalWaived > 0
                      ? _PlanMetricBoxWidget(
                          icon: Icons.discount_outlined,
                          iconColor: IconColor.info,
                          label: AppStrings.waivedSoFar,
                          value: CurrencyFormatter.format(summary.totalWaived),
                          valueColor: ContentColor.info,
                        )
                      : nextOpen != null
                          ? _PlanMetricBoxWidget(
                              icon: Icons.schedule_rounded,
                              iconColor:
                                  nextOpen.statusAt(today) ==
                                          InstallmentStatus.overdue
                                      ? IconColor.danger
                                      : IconColor.primary,
                              label: 'سررسید بعدی',
                              value: JalaliDateUtils.formatEpoch(
                                nextOpen.dueDate,
                              ),
                              valueColor:
                                  nextOpen.statusAt(today) ==
                                          InstallmentStatus.overdue
                                      ? ContentColor.danger
                                      : ContentColor.first,
                            )
                          : _PlanMetricBoxWidget(
                              icon: plan.isCancelled
                                  ? Icons.cancel_outlined
                                  : Icons.task_alt_rounded,
                              iconColor: plan.isCancelled
                                  ? IconColor.second
                                  : IconColor.success,
                              label: 'تعداد اقساط',
                              value: '$paidFa از $totalFa قسط',
                              valueColor: plan.isCancelled
                                  ? ContentColor.second
                                  : ContentColor.success,
                            ),
                ),
              ],
            ),
          ),

          // 3b) Optional Financing / Cost Breakdown Grid
          if (extraMetrics.isNotEmpty) ...[
            for (var i = 0; i < extraMetrics.length; i += 2) ...[
              const UiSpace.vertical(space: Space.s8),
              if (i + 1 < extraMetrics.length)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: extraMetrics[i]),
                      const UiSpace.horizontal(space: Space.s8),
                      Expanded(child: extraMetrics[i + 1]),
                    ],
                  ),
                )
              else
                extraMetrics[i],
            ],
          ],

          // 4) Cheque Sayadi Progress + Serial Entry CTA
          if (plan.isChequeBased && summary.installments.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s10),
            Container(
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: summary.openMissingSayadiCount > 0
                    ? BgColor.warningLight
                    : BgColor.successLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.confirmation_number_outlined,
                        size: 16,
                        color: summary.openMissingSayadiCount > 0
                            ? IconColor.warning
                            : IconColor.success,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: UiText.caption(
                          text:
                              'چک‌های صیادی: ${JalaliDateUtils.toPersianDigits('${summary.registeredSayadiCount}')} از ${JalaliDateUtils.toPersianDigits('${summary.totalCount}')} ثبت شده',
                          color: summary.openMissingSayadiCount > 0
                              ? ContentColor.warning
                              : ContentColor.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  UiOutlinedButton.icon(
                    size: UiSize.small,
                    expanded: true,
                    onPressed: onSerialCheques,
                    icon: const Icon(Icons.playlist_add_rounded, size: 16),
                    label: UiText.caption(
                      text: summary.openMissingSayadiCount > 0
                          ? 'ورود / تکمیل سریالی چک‌ها'
                          : 'ویرایش شناسه‌های صیادی',
                      color: ContentColor.primary,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 5) Dynamic Metadata Chips (Ref Code, Guarantees, Person, Default Account, Penalty)
          if (hasRefCode ||
              guarantees.isNotEmpty ||
              (linkedPersonName?.isNotEmpty ?? false) ||
              (defaultAccountTitle?.isNotEmpty ?? false) ||
              (plan.effectiveSupportsPenalty &&
                  plan.penaltyRate != null &&
                  plan.penaltyRate! > 0)) ...[
            const UiSpace.vertical(space: Space.s10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (hasRefCode)
                  _PlanMetaChipWidget(
                    icon: Icons.tag_rounded,
                    text:
                        '${plan.effectiveReferenceCodeLabel}: ${plan.referenceCode}',
                  ),
                if (linkedPersonName != null && linkedPersonName!.isNotEmpty)
                  _PlanMetaChipWidget(
                    icon: Icons.person_outline_rounded,
                    text: 'شخص مرتبط: $linkedPersonName',
                  ),
                if (defaultAccountTitle != null &&
                    defaultAccountTitle!.isNotEmpty)
                  _PlanMetaChipWidget(
                    icon: Icons.account_balance_wallet_outlined,
                    text: 'حساب پیش‌فرض: $defaultAccountTitle',
                  ),
                if (plan.effectiveSupportsPenalty &&
                    plan.penaltyRate != null &&
                    plan.penaltyRate! > 0)
                  _PlanMetaChipWidget(
                    icon: Icons.warning_amber_rounded,
                    text:
                        'جریمه دیرکرد: ${JalaliDateUtils.toPersianDigits(plan.penaltyRate.toString())}٪',
                  ),
                ...guarantees.map((g) {
                  final parts = <String>[g.guaranteeType.label];
                  if (g.name != null && g.name!.isNotEmpty) {
                    parts.add(g.name!);
                  }
                  if (g.amount != null && g.amount! > 0) {
                    parts.add(CurrencyFormatter.format(g.amount!));
                  }
                  return _PlanMetaChipWidget(
                    icon: Icons.verified_user_outlined,
                    text: 'ضمانت: ${parts.join(' • ')}',
                  );
                }),
              ],
            ),
          ],

          // 6) Plan Note
          if (plan.note != null && plan.note!.trim().isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s10),
            Container(
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: BgColor.third,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sticky_note_2_outlined,
                    size: 16,
                    color: IconColor.second,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: UiText.caption(
                      text: plan.note!.trim(),
                      color: ContentColor.second,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const UiSpace.vertical(space: Space.s12),

          // 7) Responsive Action Buttons
          LayoutBuilder(
            builder: (context, constraints) {
              final Widget? primaryButton = plan.isCancelled
                  ? UiFilledButton(
                      size: UiSize.medium,
                      expanded: true,
                      backgroundColor: BgColor.success,
                      onPressed: onRestorePlan,
                      child: UiText.t5(
                        text: AppStrings.restorePlanAction,
                        color: ContentColor.onSuccess,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    )
                  : hasPrimaryAction
                      ? (!summary.isAllSettled
                          ? UiFilledButton(
                              size: UiSize.medium,
                              expanded: true,
                              onPressed: onEarlySettle,
                              child: UiText.t5(
                                text: plan.category.earlySettleLabel,
                                color: ContentColor.onPrimary,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            )
                          : UiOutlinedButton(
                              size: UiSize.medium,
                              expanded: true,
                              borderColor: BorderColor.danger,
                              foregroundColor: ContentColor.danger,
                              onPressed: onUndoEarlySettle,
                              child: UiText.t5(
                                text: AppStrings.undoEarlySettlement,
                                color: ContentColor.danger,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ))
                      : null;

              final pdfButton = UiOutlinedButton.icon(
                size: UiSize.medium,
                expanded: true,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: UiText.t5(
                  text: AppStrings.exportPdfReport,
                  color: ContentColor.primary,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                onPressed: onExportPdf,
              );

              if (primaryButton == null) {
                return pdfButton;
              }

              final sideBySide = constraints.maxWidth >= 420;
              if (sideBySide) {
                return Row(
                  children: [
                    Expanded(child: primaryButton),
                    const UiSpace.horizontal(space: Space.s8),
                    Expanded(child: pdfButton),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  primaryButton,
                  const UiSpace.vertical(space: Space.s8),
                  pdfButton,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderStatusBadgeWidget extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const _HeaderStatusBadgeWidget({
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: UiText.caption(
        text: text,
        color: textColor,
        maxLines: 1,
      ),
    );
  }
}

class _PlanMetricBoxWidget extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;

  const _PlanMetricBoxWidget({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: BgColor.third,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: iconColor),
              const UiSpace.horizontal(space: Space.s4),
              Expanded(
                child: UiText.caption(
                  text: label,
                  color: ContentColor.second,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: UiText.t4(
              text: value,
              color: valueColor ?? ContentColor.first,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleFilterTabsWidget extends StatelessWidget {
  final int selectedIndex;
  final int unpaidCount;
  final int paidCount;
  final ValueChanged<int> onSelect;

  const _ScheduleFilterTabsWidget({
    required this.selectedIndex,
    required this.unpaidCount,
    required this.paidCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(4),
      decoration: BoxDecoration(
        color: BgColor.second,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ScheduleTabPillWidget(
              label: 'پرداخت‌نشده',
              count: unpaidCount,
              selected: selectedIndex == 0,
              onTap: () => onSelect(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ScheduleTabPillWidget(
              label: 'پرداخت‌شده',
              count: paidCount,
              selected: selectedIndex == 1,
              onTap: () => onSelect(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleTabPillWidget extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _ScheduleTabPillWidget({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected ? BgColor.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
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
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 6,
                vertical: 1,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? ContentColor.onPrimary.withValues(alpha: 0.2)
                    : BgColor.third,
                borderRadius: BorderRadius.circular(8),
              ),
              child: UiText.tiny(
                text: JalaliDateUtils.toPersianDigits('$count'),
                color: selected ? ContentColor.onPrimary : ContentColor.second,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanMetaChipWidget extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? bgColor;
  final Color? textColor;
  final Color? iconColor;

  const _PlanMetaChipWidget({
    required this.icon,
    required this.text,
    this.bgColor,
    this.textColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bgColor ?? BgColor.third,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? IconColor.second),
          const UiSpace.horizontal(space: Space.s4),
          Flexible(
            child: UiText.caption(
              text: text,
              color: textColor ?? ContentColor.second,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
