import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/attachments_section_widget.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/presentation/widgets/add_edit_cheque_sheet_widget.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bill_detail_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/utils/recurring_bill_ui.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/bill_occurrence_row_widget.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/bill_payment_sheet_widget.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/renew_bill_sheet_widget.dart';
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

class RecurringBillDetailScreen extends GetView<RecurringBillDetailController> {
  const RecurringBillDetailScreen({super.key});

  Future<void> _openEdit(RecurringBillSummaryEntity summary) async {
    final updated = await Get.toNamed(
      AppRoutes.addRecurringBill,
      arguments: summary,
    );
    if (updated == true) {
      await controller.loadDetail();
    }
  }

  Future<void> _openRenew(
    BuildContext context,
    RecurringBillSummaryEntity summary,
  ) async {
    final res = await showRenewBillSheet(
      context: context,
      bill: summary.bill,
    );
    if (res == null || summary.bill.id == null) return;
    final renewRes = await controller.renewBill(
      RenewRecurringBillParams(
        oldBillId: summary.bill.id!,
        newDefaultAmount: res.newDefaultAmount,
        newStartDateEpoch: res.newStartDateEpoch,
        newEndDateEpoch: res.newEndDateEpoch,
        renewalReminderDays: res.renewalReminderDays,
        note: res.note,
      ),
    );
    switch (renewRes) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.billRenewSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _payOccurrence(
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
    final linkedCheque = controller.chequeForOccurrence(occId);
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
        if (context.mounted &&
            linkedCheque != null &&
            linkedCheque.id != null &&
            (linkedCheque.status.isPending || linkedCheque.status.isBounced)) {
          await _promptReturnLinkedCheque(context, linkedCheque);
        }
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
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
          'این دوره به‌صورت مستقیم پرداخت شد، اما چک $chequeRef هنوز در وضعیت «${cheque.status.label}» است. آیا وضعیت چک به «مسترد / ابطال» تغییر یابد؟',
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

  Future<void> _createChequeForOccurrence(
    BuildContext context,
    RecurringBillSummaryEntity summary,
    BillOccurrenceEntity occurrence,
  ) async {
    final occId = occurrence.id;
    if (occId == null) return;
    final bill = summary.bill;
    final payload = await showAddEditChequeSheet(
      context: context,
      activeAccounts: controller.activeAccounts,
      persons: controller.persons,
      initialType: ChequeType.issued,
      initialAmount: summary.effectiveAmountFor(occurrence),
      initialDueDateEpoch: occurrence.dueDate,
      initialAccountId: bill.defaultAccountId,
      initialPersonId: bill.personId,
      initialNote:
          '${bill.title} (${RecurringBillUi.formatPeriodKey(occurrence.periodKey)})',
    );
    if (payload == null) return;

    final res = await controller.createLinkedChequeForOccurrence(
      occurrenceId: occId,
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

  Future<void> _editOccurrenceAmount(
    BuildContext context,
    BillOccurrenceEntity occurrence,
    int currentAmount,
  ) async {
    final occId = occurrence.id;
    if (occId == null) return;
    final amountController = TextEditingController(
      text: currentAmount > 0
          ? NumberFormat.decimalPattern().format(currentAmount)
          : '',
    );
    final formKey = GlobalKey<FormState>();

    final newAmount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.billEditOccurrenceAmountAction,
          color: ContentColor.first,
        ),
        content: Form(
          key: formKey,
          child: AmountTextFieldWidget(
            controller: amountController,
            label: 'مبلغ جدید این دوره',
            requiredField: true,
            showRialToTomanButton: true,
            validator: Validators.positiveAmount,
          ),
        ),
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
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiFilledButton(
                  size: UiSize.medium,
                  fitContent: true,
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final parsed =
                        CurrencyFormatter.parse(amountController.text);
                    if (parsed == null || parsed <= 0) return;
                    Navigator.of(dialogContext).pop(parsed);
                  },
                  child: UiText.t4(
                    text: AppStrings.save,
                    color: ContentColor.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    amountController.dispose();

    if (newAmount == null) return;
    final res = await controller.updateOccurrenceAmount(
      occurrenceId: occId,
      newExpectedAmount: newAmount,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('مبلغ دوره به‌روزرسانی شد', delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _confirmRollback(BuildContext context, int occurrenceId) async {
    await _showConfirmDialog(
      context: context,
      title: AppStrings.rollbackPayment,
      message: AppStrings.rollbackPaymentConfirm,
      confirmLabel: AppStrings.rollbackPayment,
      onConfirm: () async {
        final res = await controller.rollbackPayment(occurrenceId);
        switch (res) {
          case Success():
            UiSnackBar.showSuccess(AppStrings.billRollbackSuccess, delay: 180);
          case Err(:final failure):
            UiSnackBar.showFailure(failure.message, delay: 180);
        }
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    await _showConfirmDialog(
      context: context,
      title: AppStrings.billDeleteTitle,
      message: AppStrings.billDeleteConfirm,
      confirmLabel: AppStrings.delete,
      onConfirm: () async {
        final res = await controller.deleteBill();
        switch (res) {
          case Success():
            Get.back(result: true);
            UiSnackBar.showSuccess(AppStrings.billDeleteSuccess, delay: 180);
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
    final imageService = Get.find<ImageStorageService>();

    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: AppStrings.recurringBillDetailTitle,
          actions: [
            Obx(() {
              final sum = controller.summary.value;
              if (sum == null) return const SizedBox.shrink();
              return PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: IconColor.first),
                onSelected: (action) async {
                  switch (action) {
                    case 'edit':
                      await _openEdit(sum);
                    case 'renew':
                      await _openRenew(context, sum);
                    case 'toggle':
                      final res = await controller.toggleActive(
                        !sum.bill.isActive,
                      );
                      if (res is Err<void>) {
                        UiSnackBar.showFailure(res.failure.message);
                      }
                    case 'delete':
                      await _confirmDelete(context);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem<String>(
                    value: 'edit',
                    child: Text(AppStrings.edit),
                  ),
                  const PopupMenuItem<String>(
                    value: 'renew',
                    child: Text(AppStrings.billRenewAction),
                  ),
                  PopupMenuItem<String>(
                    value: 'toggle',
                    child: Text(
                      sum.bill.isActive
                          ? 'توقف تولید دوره‌های جدید'
                          : 'فعال‌سازی مجدد',
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(AppStrings.delete),
                  ),
                ],
              );
            }),
          ],
        ),
        body: UiContentArea(
          hasScroll: true,
          child: RefreshIndicator(
            onRefresh: controller.loadDetail,
            child: Obx(() {
              if (controller.isLoading.value &&
                  controller.summary.value == null) {
                return Center(child: UiLoading.medium());
              }
              final err = controller.errorMessage.value;
              if (err != null && controller.summary.value == null) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: UiMessageBox.ghost(
                      type: MessageBoxType.error,
                      title: AppStrings.unexpectedError,
                      content: err,
                    ),
                  ),
                );
              }
              final sum = controller.summary.value;
              if (sum == null) {
                return const EmptyStateWidget(
                  message: AppStrings.emptyStateDefault,
                );
              }

              final bill = sum.bill;
              final today = JalaliDateUtils.todayJalali();
              final isExpired = bill.isExpiredAt(today);
              final isRenewalDue = bill.isRenewalDueAt(today);
              final personName = controller.personNameFor(bill.personId);
              final categoryName = controller.categoryNameFor(bill.categoryId);
              final accountName =
                  controller.accountNameFor(bill.defaultAccountId);

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(top: 12, bottom: 28),
                children: [
                  _BillHeaderCardWidget(
                    summary: sum,
                    formatAmount: controller.formatAmount,
                    personName: personName,
                    categoryName: categoryName,
                    accountName: accountName,
                    onCopyIdentifier: () async {
                      final id = bill.billIdentifier;
                      if (id == null || id.isEmpty) return;
                      await Clipboard.setData(ClipboardData(text: id));
                      UiSnackBar.showSuccess('شناسه کپی شد', delay: 120);
                    },
                  ),
                  if (isRenewalDue || isExpired) ...[
                    const UiSpace.vertical(space: Space.s10),
                    UiCard.medium(
                      color: BgColor.warningLight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.event_note_outlined,
                                color: IconColor.warning,
                              ),
                              const UiSpace.horizontal(space: Space.s8),
                              Expanded(
                                child: UiText.caption(
                                  text: isExpired
                                      ? 'مدت قرارداد این هزینه ثابت به پایان رسیده است.'
                                      : 'زمان تمدید قرارداد نزدیک است (${JalaliDateUtils.formatEpoch(bill.endDate!)}).',
                                  color: ContentColor.first,
                                ),
                              ),
                            ],
                          ),
                          const UiSpace.vertical(space: Space.s8),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: UiFilledButton(
                              size: UiSize.small,
                              fitContent: true,
                              onPressed: () => _openRenew(context, sum),
                              child: UiText.caption(
                                text: AppStrings.billRenewAction,
                                color: ContentColor.onPrimary,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const UiSpace.vertical(space: Space.s10),
                  Row(
                    children: [
                      Expanded(
                        child: UiOutlinedButton.icon(
                          size: UiSize.small,
                          fitContent: true,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: UiText.caption(
                            text: AppStrings.edit,
                            color: ContentColor.primary,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => _openEdit(sum),
                        ),
                      ),
                      const UiSpace.horizontal(space: Space.s8),
                      Expanded(
                        child: UiOutlinedButton.icon(
                          size: UiSize.small,
                          fitContent: true,
                          icon: const Icon(Icons.autorenew_rounded, size: 17),
                          label: UiText.caption(
                            text: AppStrings.billRenewAction,
                            color: ContentColor.primary,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => _openRenew(context, sum),
                        ),
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s16),
                  Row(
                    children: [
                      Expanded(
                        child: UiText.t3(
                          text: AppStrings.billOccurrencesHistoryTitle,
                          color: ContentColor.first,
                          maxLines: 2,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const UiSpace.horizontal(space: Space.s8),
                      Flexible(
                        child: UiText.caption(
                          text:
                              '${JalaliDateUtils.toPersianDigits('${sum.paidCount}')} پرداخت‌شده',
                          color: ContentColor.success,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  if (sum.occurrences.isEmpty)
                    const EmptyStateWidget(
                      message:
                          'هنوز دوره‌ای برای این هزینه ثابت تولید نشده است.',
                    )
                  else
                    ...sum.occurrences.map(
                      (occ) => Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 8),
                        child: BillOccurrenceRowWidget(
                          occurrence: occ,
                          effectiveExpectedAmount:
                              sum.effectiveAmountFor(occ),
                          isVariableAmount: bill.isVariableAmount,
                          formatAmount: controller.formatAmount,
                          imageStorageService: imageService,
                          linkedCheque: occ.id != null
                              ? controller.chequeForOccurrence(occ.id!)
                              : null,
                          showCreateChequeAction:
                              bill.paymentMethod == BillPaymentMethod.cheque,
                          onPay: () => _payOccurrence(context, sum, occ),
                          onCreateCheque: () =>
                              _createChequeForOccurrence(context, sum, occ),
                          onRollback: () {
                            if (occ.id != null) {
                              _confirmRollback(context, occ.id!);
                            }
                          },
                          onSkip: () async {
                            if (occ.id == null) return;
                            final res = await controller.skipOccurrence(occ.id!);
                            if (res is Success<void>) {
                              UiSnackBar.showSuccess(
                                AppStrings.billSkipSuccess,
                                delay: 150,
                              );
                            } else if (res is Err<void>) {
                              UiSnackBar.showFailure(res.failure.message);
                            }
                          },
                          onUnskip: () async {
                            if (occ.id == null) return;
                            final res =
                                await controller.unskipOccurrence(occ.id!);
                            if (res is Success<void>) {
                              UiSnackBar.showSuccess(
                                AppStrings.billUnskipSuccess,
                                delay: 150,
                              );
                            } else if (res is Err<void>) {
                              UiSnackBar.showFailure(res.failure.message);
                            }
                          },
                          onEditAmount: () => _editOccurrenceAmount(
                            context,
                            occ,
                            sum.effectiveAmountFor(occ),
                          ),
                        ),
                      ),
                    ),
                  const UiSpace.vertical(space: Space.s12),
                  AttachmentsSectionWidget(
                    attachments: controller.attachments.toList(),
                    imageStorageService: imageService,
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
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _BillHeaderCardWidget extends StatelessWidget {
  final RecurringBillSummaryEntity summary;
  final String Function(int amount) formatAmount;
  final String? personName;
  final String? categoryName;
  final String? accountName;
  final VoidCallback onCopyIdentifier;

  const _BillHeaderCardWidget({
    required this.summary,
    required this.formatAmount,
    required this.personName,
    required this.categoryName,
    required this.accountName,
    required this.onCopyIdentifier,
  });

  @override
  Widget build(BuildContext context) {
    final bill = summary.bill;
    final today = JalaliDateUtils.todayJalali();
    final isExpired = bill.isExpiredAt(today);
    final bg = RecurringBillUi.bgColor(bill.billKind);
    final iconColor = RecurringBillUi.iconColor(bill.billKind);

    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  RecurringBillUi.iconFor(bill.billKind),
                  color: iconColor,
                  size: 22,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t3(
                      text: bill.title,
                      color: ContentColor.first,
                      maxLines: 2,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    UiText.caption(
                      text:
                          '${bill.billKind.label} • ${bill.billingCycle.label}',
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s6),
              Flexible(
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isExpired || !bill.isActive
                        ? BgColor.third
                        : BgColor.successLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: UiText.tiny(
                    text: isExpired
                        ? 'منقضی'
                        : (bill.isActive ? 'فعال' : 'متوقف'),
                    color: isExpired || !bill.isActive
                        ? ContentColor.second
                        : ContentColor.success,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s12),
          Row(
            children: [
              Expanded(
                child: _HeaderMetricWidget(
                  label: bill.isVariableAmount
                      ? 'مبلغ برآوردی'
                      : 'مبلغ هر دوره',
                  value: bill.defaultAmount > 0
                      ? formatAmount(bill.defaultAmount)
                      : 'ثبت نشده',
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: _HeaderMetricWidget(
                  label: 'مجموع پرداخت‌شده',
                  value: formatAmount(summary.totalPaidAmount),
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _InfoLineChipWidget(
                icon: RecurringBillUi.paymentMethodIcon(bill.paymentMethod),
                text: bill.paymentMethod.label,
              ),
              _InfoLineChipWidget(
                icon: Icons.calendar_today_outlined,
                text:
                    'روز ${JalaliDateUtils.toPersianDigits('${bill.dueDayOfMonth}')} هر دوره',
              ),
              if (summary.monthlyEquivalentAmount > 0 &&
                  bill.billingCycle.monthStep > 1)
                _InfoLineChipWidget(
                  icon: Icons.calculate_outlined,
                  text:
                      'معادل ماهانه: ${formatAmount(summary.monthlyEquivalentAmount)}',
                ),
              if (categoryName != null)
                _InfoLineChipWidget(
                  icon: Icons.label_outline_rounded,
                  text: categoryName!,
                ),
              if (accountName != null)
                _InfoLineChipWidget(
                  icon: Icons.account_balance_outlined,
                  text: accountName!,
                ),
              if (personName != null)
                _InfoLineChipWidget(
                  icon: Icons.person_outline_rounded,
                  text: personName!,
                ),
            ],
          ),
          if (bill.billIdentifier != null &&
              bill.billIdentifier!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s10),
            InkWell(
              onTap: onCopyIdentifier,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: BgColor.third,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: UiText.caption(
                        text:
                            '${bill.billKind.identifierLabel}: ${bill.billIdentifier}',
                        color: ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.copy_rounded, size: 16, color: IconColor.primary),
                  ],
                ),
              ),
            ),
          ],
          const UiSpace.vertical(space: Space.s8),
          UiText.tiny(
            text:
                'شروع: ${JalaliDateUtils.formatEpoch(bill.startDate)}${bill.endDate != null ? ' • پایان: ${JalaliDateUtils.formatEpoch(bill.endDate!)}' : ''}',
            color: ContentColor.second,
          ),
          if (bill.note != null && bill.note!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s6),
            UiText.caption(
              text: bill.note!,
              color: ContentColor.second,
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderMetricWidget extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderMetricWidget({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(10),
      decoration: BoxDecoration(
        color: BgColor.third,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiText.tiny(
            text: label,
            color: ContentColor.second,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: UiText.t4(
              text: value,
              color: ContentColor.first,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLineChipWidget extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLineChipWidget({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: BgColor.third,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: IconColor.second),
          const SizedBox(width: 4),
          Flexible(
            child: UiText.tiny(
              text: text,
              color: ContentColor.first,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
