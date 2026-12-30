import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/cheques/presentation/widgets/add_edit_cheque_sheet_widget.dart';
import 'package:paapp/features/cheques/presentation/widgets/cheque_card_widget.dart';
import 'package:paapp/features/cheques/presentation/widgets/pass_cheque_sheet_widget.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class ChequesTabWidget extends StatelessWidget {
  final ChequesController controller;
  final VoidCallback onAddCheque;

  const ChequesTabWidget({
    super.key,
    required this.controller,
    required this.onAddCheque,
  });

  Future<void> _handlePass(BuildContext context, ChequeEntity cheque) async {
    final id = cheque.id;
    if (id == null) return;
    final payload = await showPassChequeSheet(
      context: context,
      cheque: cheque,
      activeAccounts: controller.activeAccounts,
    );
    if (payload == null) return;

    final res = await controller.passCheque(
      chequeId: id,
      accountId: payload.accountId,
      passDateEpoch: payload.passDateEpoch,
      note: payload.note,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.chequePassSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _handleEdit(BuildContext context, ChequeEntity cheque) async {
    final id = cheque.id;
    if (id == null) return;
    final payload = await showAddEditChequeSheet(
      context: context,
      activeAccounts: controller.activeAccounts,
      persons: controller.persons,
      existing: cheque,
    );
    if (payload == null) return;

    final res = await controller.updateCheque(
      chequeId: id,
      type: payload.type,
      sayadiId: payload.sayadiId,
      amount: payload.amount,
      dueDateEpoch: payload.dueDateEpoch,
      bankName: payload.bankName,
      accountId: payload.accountId,
      personId: payload.personId,
      isSayadRegistered: payload.isSayadRegistered,
      localReceiptSourcePath: payload.localReceiptSourcePath,
      clearReceiptPath: payload.clearReceiptPath,
      note: payload.note,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.chequeUpdateSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _confirmAction({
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChequesSummaryBannerWidget(controller: controller),
        Obx(() {
          final warnings = controller.coverageWarnings;
          if (warnings.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsetsDirectional.only(top: 10),
            child: _CoverageWarningsCardWidget(
              warnings: warnings,
              formatAmount: controller.formatAmount,
            ),
          );
        }),
        const UiSpace.vertical(space: Space.s12),
        Obx(
          () => UiTextField(
            controller: controller.searchController,
            hint: AppStrings.chequesSearchHint,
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
              itemCount: ChequeFilter.values.length,
              separatorBuilder: (_, _) =>
                  const UiSpace.horizontal(space: Space.s6),
              itemBuilder: (_, index) {
                final filter = ChequeFilter.values[index];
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
            onRefresh: controller.loadCheques,
            child: Obx(() {
              if (controller.isLoading.value &&
                  controller.allCheques.isEmpty) {
                return Center(child: UiLoading.medium());
              }
              final error = controller.errorMessage.value;
              if (error != null && controller.allCheques.isEmpty) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 24),
                    child: UiMessageBox.ghost(
                      type: MessageBoxType.error,
                      title: AppStrings.unexpectedError,
                      content: error,
                    ),
                  ),
                );
              }
              if (controller.displayedCheques.isEmpty) {
                return EmptyStateWidget(
                  message: controller.allCheques.isEmpty
                      ? AppStrings.noChequesEmpty
                      : AppStrings.noFilteredResults,
                  actionLabel:
                      controller.allCheques.isEmpty ? AppStrings.addChequeFab : null,
                  onAction: controller.allCheques.isEmpty ? onAddCheque : null,
                );
              }
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(top: 4, bottom: 88),
                itemCount: controller.displayedCheques.length,
                separatorBuilder: (_, _) =>
                    const UiSpace.vertical(space: Space.s8),
                itemBuilder: (_, index) {
                  final ch = controller.displayedCheques[index];
                  final id = ch.id ?? 0;
                  return ChequeCardWidget(
                    cheque: ch,
                    formatAmount: controller.formatAmount,
                    accountName: controller.accountNameFor(ch.accountId),
                    personName: controller.personNameFor(ch.personId),
                    imageStorageService: controller.imageStorageService,
                    onPass: () => _handlePass(context, ch),
                    onBounce: () => _confirmAction(
                      context: context,
                      title: AppStrings.chequeBounceAction,
                      message:
                          'آیا مطمئن هستید که این چک برگشت خورده است؟',
                      confirmLabel: AppStrings.confirm,
                      onConfirm: () async {
                        final res = await controller.bounceCheque(id);
                        switch (res) {
                          case Success():
                            UiSnackBar.showSuccess(
                              AppStrings.chequeBounceSuccess,
                              delay: 150,
                            );
                          case Err(:final failure):
                            UiSnackBar.showFailure(failure.message);
                        }
                      },
                    ),
                    onReturn: () => _confirmAction(
                      context: context,
                      title: AppStrings.chequeReturnAction,
                      message:
                          'وضعیت چک به مسترد / ابطال‌شده تغییر یابد؟',
                      confirmLabel: AppStrings.confirm,
                      confirmColor: BgColor.warning,
                      onConfirm: () async {
                        final res = await controller.returnCheque(id);
                        switch (res) {
                          case Success():
                            UiSnackBar.showSuccess(
                              AppStrings.chequeReturnSuccess,
                              delay: 150,
                            );
                          case Err(:final failure):
                            UiSnackBar.showFailure(failure.message);
                        }
                      },
                    ),
                    onRevertPending: () => _confirmAction(
                      context: context,
                      title: AppStrings.chequeRevertPendingAction,
                      message: ch.status.isPassed
                          ? 'تراکنش حساب و تسویه قسط/دوره متصل به این چک نیز لغو می‌شود. ادامه می‌دهید؟'
                          : 'چک دوباره به وضعیت در انتظار وصول برگردد؟',
                      confirmLabel: AppStrings.confirm,
                      confirmColor: BgColor.primary,
                      onConfirm: () async {
                        final res = await controller.revertToPending(id);
                        switch (res) {
                          case Success():
                            UiSnackBar.showSuccess(
                              AppStrings.chequeRevertSuccess,
                              delay: 150,
                            );
                          case Err(:final failure):
                            UiSnackBar.showFailure(failure.message);
                        }
                      },
                    ),
                    onEdit: () => _handleEdit(context, ch),
                    onDelete: () => _confirmAction(
                      context: context,
                      title: AppStrings.chequeDeleteTitle,
                      message: AppStrings.chequeDeleteConfirm,
                      confirmLabel: AppStrings.delete,
                      onConfirm: () async {
                        final res = await controller.deleteCheque(id);
                        switch (res) {
                          case Success():
                            UiSnackBar.showSuccess(
                              AppStrings.chequeDeleteSuccess,
                              delay: 150,
                            );
                          case Err(:final failure):
                            UiSnackBar.showFailure(failure.message);
                        }
                      },
                    ),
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

class _ChequesSummaryBannerWidget extends StatelessWidget {
  final ChequesController controller;

  const _ChequesSummaryBannerWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final issuedSum = controller.issuedPendingTotal.value;
      final receivedSum = controller.receivedPendingTotal.value;
      final urgent = controller.overdueOrBouncedCount.value;
      final unregistered = controller.unregisteredSayadCount.value;

      return UiCard.medium(
        color: BgColor.primaryLight,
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
                        text: 'چک‌های صادره در جریان',
                        color: ContentColor.second,
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: UiText.t3(
                          text: controller.formatAmount(issuedSum),
                          color: ContentColor.primary,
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
                      color: urgent > 0
                          ? BgColor.dangerLight
                          : BgColor.successLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: UiText.caption(
                      text: urgent > 0
                          ? '${JalaliDateUtils.toPersianDigits('$urgent')} چک نیازمند پیگیری'
                          : 'وضعیت پایدار',
                      color: urgent > 0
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
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: BgColor.second,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: UiText.tiny(
                    text:
                        'چک دریافتی در انتظار: ${controller.formatAmount(receivedSum)}',
                    color: ContentColor.success,
                    maxLines: 1,
                  ),
                ),
                if (unregistered > 0)
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: BgColor.warningLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: UiText.tiny(
                      text:
                          '${JalaliDateUtils.toPersianDigits('$unregistered')} چک ثبت‌نشده صیاد',
                      color: ContentColor.warning,
                      maxLines: 1,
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

class _CoverageWarningsCardWidget extends StatelessWidget {
  final List<ChequeCoverageEntity> warnings;
  final String Function(int amount) formatAmount;

  const _CoverageWarningsCardWidget({
    required this.warnings,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final first = warnings.first;
    final isUrgent = first.windowDays <= 7;
    return UiCard.medium(
      color: isUrgent ? BgColor.dangerLight : BgColor.warningLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: isUrgent ? IconColor.danger : IconColor.warning,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: UiText.t5(
                  text: AppStrings.chequeCoverageAlertTitle,
                  color: isUrgent ? ContentColor.danger : ContentColor.warning,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s6),
          ...warnings.map(
            (w) => Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 4),
              child: UiText.caption(
                text:
                    'حساب «${w.accountName}» برای ${JalaliDateUtils.toPersianDigits('${w.chequeCount}')} چک در ${JalaliDateUtils.toPersianDigits('${w.windowDays}')} روز آینده ${formatAmount(w.deficitAmount)} کسری موجودی دارد.',
                color: ContentColor.first,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
