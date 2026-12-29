import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/entities/settlement_checkpoint_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/presentation/controllers/person_detail_controller.dart';
import 'package:paapp/features/persons/presentation/widgets/add_edit_person_entry_sheet_widget.dart';
import 'package:paapp/features/persons/presentation/widgets/add_edit_person_sheet_widget.dart';
import 'package:paapp/features/persons/presentation/widgets/person_entry_card_widget.dart';
import 'package:paapp/features/persons/presentation/widgets/person_linked_commitments_card_widget.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class PersonDetailScreen extends GetView<PersonDetailController> {
  const PersonDetailScreen({super.key});

  Future<void> _copyValue(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    UiSnackBar.showSuccess('$label ${AppStrings.copiedToClipboard}');
  }

  Future<void> _editPerson(BuildContext context, PersonEntity person) async {
    if (person.id == null) return;
    final payload = await showAddEditPersonSheet(
      context: context,
      initialPerson: person,
    );
    if (payload == null) return;
    final res = await controller.updatePerson(
      UpdatePersonParams(
        id: person.id!,
        name: payload.name,
        phone: payload.phone,
        cardNumber: payload.cardNumber,
        iban: payload.iban,
        groupTag: payload.groupTag,
        includeInNetWorth: payload.includeInNetWorth,
      ),
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('مشخصات شخص به‌روزرسانی شد');
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _confirmDeletePerson(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.personDeleteTitle,
          color: ContentColor.first,
        ),
        content: UiText.t6(
          text: AppStrings.personDeleteConfirm,
          color: ContentColor.second,
        ),
        actions: [
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: UiText.t5(
              text: AppStrings.cancel,
              color: ContentColor.second,
            ),
          ),
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: UiText.t5(
              text: AppStrings.delete,
              color: ContentColor.danger,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final res = await controller.deletePerson();
    switch (res) {
      case Success():
        Get.back<void>();
        UiSnackBar.showSuccess('شخص حذف شد');
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openEntrySheet(
    BuildContext context, {
    required PersonEntryType initialType,
    PersonEntryEntity? existingEntry,
  }) async {
    final payload = await showAddEditPersonEntrySheet(
      context: context,
      initialType: initialType,
      activeAccounts: controller.activeAccounts.toList(),
      imageStorageService: controller.imageStorageService,
      existingEntry: existingEntry,
    );
    if (payload == null) return;

    final res = await controller.saveEntry(
      existingEntryId: existingEntry?.id,
      type: payload.type,
      amount: payload.amount,
      title: payload.title,
      note: payload.note,
      entryDate: payload.entryDate,
      dueDate: payload.dueDate,
      trackingCode: payload.trackingCode,
      existingReceiptPath: existingEntry?.receiptPath,
      localReceiptSourcePath: payload.localReceiptSourcePath,
      removeExistingReceipt: payload.removeExistingReceipt,
      accountId: payload.accountId,
      items: payload.items,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(
          existingEntry == null ? 'رویداد ثبت شد' : 'رویداد ویرایش شد',
        );
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _confirmDeleteEntry(
    BuildContext context,
    PersonEntryEntity entry,
  ) async {
    if (entry.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(text: 'حذف رویداد', color: ContentColor.first),
        content: UiText.t6(
          text: AppStrings.personDeleteEntryConfirm,
          color: ContentColor.second,
        ),
        actions: [
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: UiText.t5(
              text: AppStrings.cancel,
              color: ContentColor.second,
            ),
          ),
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: UiText.t5(
              text: AppStrings.delete,
              color: ContentColor.danger,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final res = await controller.deleteEntry(entry.id!);
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('رویداد حذف شد');
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _confirmClosePeriod(BuildContext context) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.personClosePeriodAction,
          color: ContentColor.first,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UiText.t6(
              text: AppStrings.personClosePeriodConfirm,
              color: ContentColor.second,
            ),
            const UiSpace.vertical(space: Space.s10),
            UiTextField(
              controller: noteController,
              hint: '${AppStrings.personClosePeriodNoteLabel} ${AppStrings.optional}',
            ),
          ],
        ),
        actions: [
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: UiText.t5(
              text: AppStrings.cancel,
              color: ContentColor.second,
            ),
          ),
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: UiText.t5(
              text: AppStrings.confirm,
              color: ContentColor.primary,
            ),
          ),
        ],
      ),
    );
    final noteText = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true) return;

    final res = await controller.closeSettlementPeriod(
      note: noteText.isEmpty ? null : noteText,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('دوره با موفقیت بسته و تسویه ثبت شد');
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _confirmReopenPeriod(
    BuildContext context,
    SettlementCheckpointEntity checkpoint,
    bool isLatest,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.personReopenPeriodAction,
          color: ContentColor.first,
        ),
        content: UiText.t6(
          text: isLatest
              ? AppStrings.personReopenLatestConfirm
              : AppStrings.personReopenCascadeConfirm,
          color: ContentColor.second,
        ),
        actions: [
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: UiText.t5(
              text: AppStrings.cancel,
              color: ContentColor.second,
            ),
          ),
          UiTextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: UiText.t5(
              text: AppStrings.personReopenPeriodAction,
              color: ContentColor.warning,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await controller.reopenSettlementPeriod(checkpoint.id);
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('دوره تسویه بازگشایی شد');
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openExportChooser(BuildContext context) async {
    await UiBottomSheet(
      context,
      title: AppStrings.personExportStatementAction,
      showClose: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiFilledButton.icon(
            expanded: true,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: UiText.t5(
              text: AppStrings.personExportPdfAction,
              color: ContentColor.onPrimary,
            ),
            onPressed: () async {
              Navigator.of(context, rootNavigator: true).pop();
              await controller.exportPdf();
            },
          ),
          const UiSpace.vertical(space: Space.s8),
          UiOutlinedButton.icon(
            expanded: true,
            icon: const Icon(Icons.image_outlined, size: 18),
            label: UiText.t5(
              text: AppStrings.personExportImageAction,
              color: ContentColor.primary,
            ),
            onPressed: () async {
              Navigator.of(context, rootNavigator: true).pop();
              await controller.exportImage();
            },
          ),
        ],
      ),
    ).show<void>();
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: AppStrings.personDetailTitle,
          actions: [
            Obx(() {
              final current = controller.detail.value;
              if (current == null) return const SizedBox.shrink();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: AppStrings.personExportStatementAction,
                    onPressed: () => _openExportChooser(context),
                    icon: Icon(Icons.share_outlined, color: IconColor.first),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, color: IconColor.first),
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editPerson(context, current.person);
                      } else if (value == 'delete') {
                        _confirmDeletePerson(context);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem<String>(
                        value: 'edit',
                        child: UiText.t6(
                          text: AppStrings.editPersonTitle,
                          color: ContentColor.first,
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: UiText.t6(
                          text: AppStrings.personDeleteTitle,
                          color: ContentColor.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ],
        ),
        bottomNavigationBar: Obx(() {
          if (controller.detail.value == null) {
            return const SizedBox.shrink();
          }
          return _BottomLedgerActionsBar(
            isSubmitting: controller.isSubmitting.value,
            onAction: (type) => _openEntrySheet(context, initialType: type),
          );
        }),
        body: UiContentArea(
          hasScroll: true,
          child: Obx(() {
            if (controller.isLoading.value &&
                controller.detail.value == null) {
              return Center(child: UiLoading.medium());
            }
            final error = controller.errorMessage.value;
            final current = controller.detail.value;
            if (current == null) {
              return Center(
                child: UiMessageBox.ghost(
                  type: MessageBoxType.error,
                  title: AppStrings.unexpectedError,
                  content: error ?? AppStrings.databaseError,
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: controller.loadDetail,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(top: 8, bottom: 24),
                children: [
                  _PersonProfileHeaderCard(
                    detail: current,
                    formatAmount: controller.formatAmount,
                    onCopyPhone: current.person.phone == null
                        ? null
                        : () => _copyValue(current.person.phone!, 'شماره تماس'),
                    onCopyCard: current.person.cardNumber == null
                        ? null
                        : () => _copyValue(
                              current.person.cardNumber!,
                              'شماره کارت',
                            ),
                    onCopyIban: current.person.iban == null
                        ? null
                        : () => _copyValue(current.person.iban!, 'شماره شبا'),
                    onExport: () => _openExportChooser(context),
                    onClosePeriod: current.canCloseSettlement
                        ? () => _confirmClosePeriod(context)
                        : null,
                  ),
                  if (current.hasLinkedCommitments) ...[
                    const UiSpace.vertical(space: Space.s12),
                    PersonLinkedCommitmentsCardWidget(
                      detail: current,
                      formatAmount: controller.formatAmount,
                      onOpenPlan: (planId) => Get.toNamed(
                        AppRoutes.installmentPlanDetail,
                        arguments: planId,
                      ),
                      onOpenBill: (billId) => Get.toNamed(
                        AppRoutes.recurringBillDetail,
                        arguments: billId,
                      ),
                      onOpenCheques: () {
                        Get.back<void>();
                        if (Get.isRegistered<MainNavigationController>()) {
                          Get.find<MainNavigationController>()
                              .goToInstallments(subTabIndex: 2);
                        }
                      },
                    ),
                  ],
                  const UiSpace.vertical(space: Space.s16),
                  Row(
                    children: [
                      Expanded(
                        child: UiText.t4(
                          text: AppStrings.personOpenEntriesTitle,
                          color: ContentColor.first,
                        ),
                      ),
                      UiText.caption(
                        text:
                            '${JalaliDateUtils.toPersianDigits('${current.openEntries.length}')} مورد',
                        color: ContentColor.second,
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  if (current.openEntries.isEmpty)
                    UiCard.medium(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(14),
                        child: UiText.t6(
                          text: AppStrings.personNoOpenEntries,
                          color: ContentColor.second,
                        ),
                      ),
                    )
                  else
                    for (final entry in current.openEntries) ...[
                      Obx(() {
                        final id = entry.id ?? -1;
                        final expanded =
                            !controller.expandedEntryItemIds.contains(id);
                        return PersonEntryCardWidget(
                          entry: entry,
                          formatAmount: controller.formatAmount,
                          imageStorageService: controller.imageStorageService,
                          itemsExpanded: expanded,
                          onToggleItems: entry.hasItems && entry.id != null
                              ? () => controller.toggleEntryItemsExpanded(
                                    entry.id!,
                                  )
                              : null,
                          onEdit: () => _openEntrySheet(
                            context,
                            initialType: entry.type,
                            existingEntry: entry,
                          ),
                          onDelete: () => _confirmDeleteEntry(context, entry),
                        );
                      }),
                      const UiSpace.vertical(space: Space.s8),
                    ],
                  if (current.closedPeriods.isNotEmpty) ...[
                    const UiSpace.vertical(space: Space.s12),
                    UiText.t4(
                      text: AppStrings.personClosedPeriodsTitle,
                      color: ContentColor.first,
                    ),
                    const UiSpace.vertical(space: Space.s8),
                    for (var idx = 0;
                        idx < current.closedPeriods.length;
                        idx++) ...[
                      _ClosedPeriodCard(
                        checkpoint: current.closedPeriods[idx],
                        isLatest: idx == 0,
                        controller: controller,
                        onReopen: () => _confirmReopenPeriod(
                          context,
                          current.closedPeriods[idx],
                          idx == 0,
                        ),
                      ),
                      const UiSpace.vertical(space: Space.s8),
                    ],
                  ],
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _PersonProfileHeaderCard extends StatelessWidget {
  final PersonDetailEntity detail;
  final String Function(int amount) formatAmount;
  final VoidCallback? onCopyPhone;
  final VoidCallback? onCopyCard;
  final VoidCallback? onCopyIban;
  final VoidCallback onExport;
  final VoidCallback? onClosePeriod;

  const _PersonProfileHeaderCard({
    required this.detail,
    required this.formatAmount,
    required this.onCopyPhone,
    required this.onCopyCard,
    required this.onCopyIban,
    required this.onExport,
    required this.onClosePeriod,
  });

  @override
  Widget build(BuildContext context) {
    final person = detail.person;
    final net = detail.netBalance;
    final isReceivable = net > 0;
    final isDebt = net < 0;
    final netColor = isReceivable
        ? ContentColor.success
        : isDebt
            ? ContentColor.danger
            : ContentColor.second;
    final netBg = isReceivable
        ? BgColor.successLight
        : isDebt
            ? BgColor.dangerLight
            : BgColor.third;
    final netLabel = isReceivable
        ? AppStrings.personStatusReceivable
        : isDebt
            ? AppStrings.personStatusDebt
            : AppStrings.personStatusSettled;

    return UiCard.medium(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: netBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: UiText.t2(
                    text: person.name.trim().isEmpty
                        ? '؟'
                        : person.name.trim().substring(0, 1),
                    color: netColor,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.t2(
                        text: person.name,
                        color: ContentColor.first,
                        maxLines: 2,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const UiSpace.vertical(space: Space.s4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: BgColor.third,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: UiText.tiny(
                              text: person.group.label,
                              color: ContentColor.second,
                            ),
                          ),
                          if (!person.includeInNetWorth)
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: BgColor.warningLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: UiText.tiny(
                                text: AppStrings.personProfileExcludedHint,
                                color: ContentColor.warning,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (onCopyPhone != null ||
                onCopyCard != null ||
                onCopyIban != null) ...[
              const UiSpace.vertical(space: Space.s10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (onCopyPhone != null)
                    _CopyChip(
                      icon: Icons.phone_outlined,
                      label: CurrencyFormatter.toPersianDigits(person.phone!),
                      onTap: onCopyPhone!,
                    ),
                  if (onCopyCard != null)
                    _CopyChip(
                      icon: Icons.credit_card_outlined,
                      label: CurrencyFormatter.toPersianDigits(
                        person.cardNumber!,
                      ),
                      onTap: onCopyCard!,
                    ),
                  if (onCopyIban != null)
                    _CopyChip(
                      icon: Icons.account_balance_outlined,
                      label: person.iban!,
                      onTap: onCopyIban!,
                    ),
                ],
              ),
            ],
            const UiSpace.vertical(space: Space.s12),
            Container(
              padding: const EdgeInsetsDirectional.all(12),
              decoration: BoxDecoration(
                color: netBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  UiText.caption(text: netLabel, color: netColor),
                  const UiSpace.vertical(space: Space.s4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: UiText.t2(
                        text: formatAmount(net.abs()),
                        color: netColor,
                      ),
                    ),
                  ),
                  if (detail.openEntries.isNotEmpty) ...[
                    const UiSpace.vertical(space: Space.s6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        UiText.tiny(
                          text:
                              'افزایش طلب / پرداخت: ${formatAmount(detail.openCreditsTotal)}',
                          color: ContentColor.second,
                        ),
                        UiText.tiny(
                          text:
                              'بدهی / دریافت: ${formatAmount(detail.openDebtsTotal)}',
                          color: ContentColor.second,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const UiSpace.vertical(space: Space.s10),
            UiOutlinedButton.icon(
              size: UiSize.small,
              expanded: true,
              icon: const Icon(Icons.ios_share_rounded, size: 17),
              label: UiText.caption(
                text: AppStrings.personExportStatementAction,
                color: ContentColor.primary,
              ),
              onPressed: onExport,
            ),
            if (onClosePeriod != null) ...[
              const UiSpace.vertical(space: Space.s8),
              UiFilledButton.icon(
                size: UiSize.small,
                expanded: true,
                icon: const Icon(Icons.lock_clock_outlined, size: 17),
                label: UiText.caption(
                  text: AppStrings.personClosePeriodAction,
                  color: ContentColor.onPrimary,
                ),
                onPressed: onClosePeriod,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CopyChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CopyChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: BgColor.third,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: BorderColor.first),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: IconColor.primary),
            const UiSpace.horizontal(space: Space.s4),
            Flexible(
              child: UiText.tiny(
                text: label,
                color: ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
            const UiSpace.horizontal(space: Space.s4),
            Icon(Icons.copy_rounded, size: 12, color: IconColor.second),
          ],
        ),
      ),
    );
  }
}

class _ClosedPeriodCard extends StatelessWidget {
  final SettlementCheckpointEntity checkpoint;
  final bool isLatest;
  final PersonDetailController controller;
  final VoidCallback onReopen;

  const _ClosedPeriodCard({
    required this.checkpoint,
    required this.isLatest,
    required this.controller,
    required this.onReopen,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isExpanded = controller.expandedPeriodIds.contains(checkpoint.id);
      return UiCard.medium(
        color: BgColor.second,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => controller.togglePeriodExpanded(checkpoint.id),
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 20,
                      color: IconColor.success,
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiText.t6(
                            text:
                                'تسویه ${JalaliDateUtils.formatEpoch(checkpoint.settledAt)}',
                            color: ContentColor.first,
                          ),
                          UiText.tiny(
                            text:
                                '${JalaliDateUtils.toPersianDigits('${checkpoint.entries.length}')} ردیف • گردش دوره: ${controller.formatAmount(checkpoint.totalCreditTurnover)}',
                            color: ContentColor.second,
                          ),
                          if (checkpoint.note != null &&
                              checkpoint.note!.isNotEmpty)
                            UiText.tiny(
                              text: checkpoint.note!,
                              color: ContentColor.third,
                              maxLines: 2,
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      isExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: IconColor.second,
                    ),
                  ],
                ),
              ),
              if (isExpanded) ...[
                const UiSpace.vertical(space: Space.s8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: UiTextButton(
                    size: UiSize.small,
                    fitContent: true,
                    onPressed: onReopen,
                    child: UiText.caption(
                      text: isLatest
                          ? AppStrings.personReopenPeriodAction
                          : '${AppStrings.personReopenPeriodAction} (آبشاری)',
                      color: ContentColor.warning,
                    ),
                  ),
                ),
                const UiSpace.vertical(space: Space.s4),
                for (final entry in checkpoint.entries) ...[
                  PersonEntryCardWidget(
                    entry: entry,
                    formatAmount: controller.formatAmount,
                    imageStorageService: controller.imageStorageService,
                    readOnly: true,
                  ),
                  const UiSpace.vertical(space: Space.s6),
                ],
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _BottomLedgerActionsBar extends StatelessWidget {
  final bool isSubmitting;
  final ValueChanged<PersonEntryType> onAction;

  const _BottomLedgerActionsBar({
    required this.isSubmitting,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BgColor.bar,
        border: Border(top: BorderSide(color: BorderColor.divider)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _LedgerActionButton(
                    label: PersonEntryType.debtIncrease.label,
                    icon: Icons.arrow_downward_rounded,
                    bgColor: BgColor.dangerLight,
                    fgColor: ContentColor.danger,
                    onPressed: isSubmitting
                        ? null
                        : () => onAction(PersonEntryType.debtIncrease),
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: _LedgerActionButton(
                    label: PersonEntryType.creditIncrease.label,
                    icon: Icons.arrow_upward_rounded,
                    bgColor: BgColor.successLight,
                    fgColor: ContentColor.success,
                    onPressed: isSubmitting
                        ? null
                        : () => onAction(PersonEntryType.creditIncrease),
                  ),
                ),
              ],
            ),
            const UiSpace.vertical(space: Space.s6),
            Row(
              children: [
                Expanded(
                  child: _LedgerActionButton(
                    label: PersonEntryType.paymentMade.label,
                    icon: Icons.outbound_outlined,
                    bgColor: BgColor.primaryLight,
                    fgColor: ContentColor.primary,
                    onPressed: isSubmitting
                        ? null
                        : () => onAction(PersonEntryType.paymentMade),
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: _LedgerActionButton(
                    label: PersonEntryType.paymentReceived.label,
                    icon: Icons.move_to_inbox_outlined,
                    bgColor: BgColor.warningLight,
                    fgColor: ContentColor.warning,
                    onPressed: isSubmitting
                        ? null
                        : () => onAction(PersonEntryType.paymentReceived),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback? onPressed;

  const _LedgerActionButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 8,
            vertical: 9,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fgColor),
              const UiSpace.horizontal(space: Space.s4),
              Flexible(
                child: UiText.caption(
                  text: label,
                  color: fgColor,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
