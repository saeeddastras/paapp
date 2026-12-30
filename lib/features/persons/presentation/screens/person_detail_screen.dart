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
import 'package:paapp/features/persons/presentation/widgets/settle_person_sheet_widget.dart';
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

  Future<void> _openSettleSheet(
    BuildContext context,
    PersonDetailEntity current, {
    PersonEntryEntity? existingSettlement,
    PersonEntryEntity? targetEntry,
  }) async {
    if (existingSettlement == null &&
        targetEntry == null &&
        current.netBalance == 0) {
      return;
    }
    if (existingSettlement == null &&
        targetEntry != null &&
        targetEntry.isItemSettled) {
      return;
    }

    PersonEntryEntity? resolvedTarget = targetEntry;
    if (resolvedTarget == null && existingSettlement?.targetEntryId != null) {
      for (final e in current.openEntries) {
        if (e.id == existingSettlement!.targetEntryId) {
          resolvedTarget = e;
          break;
        }
      }
    }

    final payload = await showSettlePersonSheet(
      context: context,
      personName: current.person.name,
      currentNetBalance: current.netBalance,
      activeAccounts: controller.activeAccounts.toList(),
      imageStorageService: controller.imageStorageService,
      existingEntry: existingSettlement,
      targetEntry: resolvedTarget,
    );
    if (payload == null) return;

    final res = await controller.saveSettlement(
      existingEntryId: existingSettlement?.id,
      type: payload.type,
      amount: payload.amount,
      title: payload.title,
      note: payload.note,
      entryDate: payload.entryDate,
      trackingCode: payload.trackingCode,
      existingReceiptPath: existingSettlement?.receiptPath,
      localReceiptSourcePath: payload.localReceiptSourcePath,
      removeExistingReceipt: payload.removeExistingReceipt,
      accountId: payload.accountId,
      targetEntryId: payload.targetEntryId,
      closePeriodAfterSettle: payload.closePeriodAfterSettle,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(
          existingSettlement == null
              ? AppStrings.personSettleSuccess
              : 'تسویه با موفقیت ویرایش شد',
        );
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openEntrySheet(
    BuildContext context, {
    required PersonEntryType initialType,
    PersonEntryEntity? existingEntry,
  }) async {
    if (existingEntry != null && existingEntry.type.isSettlement) {
      final current = controller.detail.value;
      if (current != null) {
        await _openSettleSheet(
          context,
          current,
          existingSettlement: existingEntry,
        );
      }
      return;
    }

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
              hint:
                  '${AppStrings.personClosePeriodNoteLabel} ${AppStrings.optional}',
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
          final current = controller.detail.value;
          if (current == null) {
            return const SizedBox.shrink();
          }
          return _BottomLedgerActionsBar(
            netBalance: current.netBalance,
            isSubmitting: controller.isSubmitting.value,
            onAction: (type) => _openEntrySheet(context, initialType: type),
            onSettle: () => _openSettleSheet(context, current),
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

            final filteredEntries = controller.filteredOpenEntries(current);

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
                    onSettle: current.netBalance != 0
                        ? () => _openSettleSheet(context, current)
                        : null,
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
                        child: UiText.t3(
                          text: AppStrings.personOpenEntriesTitle,
                          color: ContentColor.first,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: BgColor.second,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: BorderColor.divider),
                        ),
                        child: UiText.caption(
                          text:
                              '${JalaliDateUtils.toPersianDigits('${filteredEntries.length}')} مورد',
                          color: ContentColor.second,
                        ),
                      ),
                    ],
                  ),
                  if (current.openEntries.length > 1) ...[
                    const UiSpace.vertical(space: Space.s10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _EntryFilterChip(
                            label:
                                '${AppStrings.filterAll} (${JalaliDateUtils.toPersianDigits('${current.openEntries.length}')})',
                            selected: controller.entryFilter.value == 'ALL',
                            onTap: () => controller.setEntryFilter('ALL'),
                          ),
                          const UiSpace.horizontal(space: Space.s6),
                          _EntryFilterChip(
                            label:
                                'بدهی‌ها (${JalaliDateUtils.toPersianDigits('${current.openEntries.where((e) => e.type == PersonEntryType.debtIncrease).length}')})',
                            selected: controller.entryFilter.value == 'DEBT',
                            onTap: () => controller.setEntryFilter('DEBT'),
                          ),
                          const UiSpace.horizontal(space: Space.s6),
                          _EntryFilterChip(
                            label:
                                'بستانکاری‌ها (${JalaliDateUtils.toPersianDigits('${current.openEntries.where((e) => e.type == PersonEntryType.creditIncrease).length}')})',
                            selected: controller.entryFilter.value == 'CREDIT',
                            onTap: () => controller.setEntryFilter('CREDIT'),
                          ),
                          const UiSpace.horizontal(space: Space.s6),
                          _EntryFilterChip(
                            label:
                                'تسویه‌ها (${JalaliDateUtils.toPersianDigits('${current.openEntries.where((e) => e.type.isSettlement).length}')})',
                            selected:
                                controller.entryFilter.value == 'SETTLEMENT',
                            onTap: () =>
                                controller.setEntryFilter('SETTLEMENT'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const UiSpace.vertical(space: Space.s10),
                  if (current.openEntries.isEmpty)
                    UiCard.medium(
                      child: Row(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 20,
                            color: IconColor.third,
                          ),
                          const UiSpace.horizontal(space: Space.s8),
                          Expanded(
                            child: UiText.t6(
                              text: AppStrings.personNoOpenEntries,
                              color: ContentColor.second,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (filteredEntries.isEmpty)
                    UiCard.medium(
                      child: Row(
                        children: [
                          Icon(
                            Icons.filter_list_off_rounded,
                            size: 20,
                            color: IconColor.third,
                          ),
                          const UiSpace.horizontal(space: Space.s8),
                          Expanded(
                            child: UiText.t6(
                              text: AppStrings.noFilteredResults,
                              color: ContentColor.second,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final entry in filteredEntries) ...[
                      PersonEntryCardWidget(
                        entry: entry,
                        formatAmount: controller.formatAmount,
                        imageStorageService: controller.imageStorageService,
                        linkedAccountName: entry.linkedAccountId == null
                            ? null
                            : controller.accountNameById(
                                entry.linkedAccountId,
                              ),
                        targetEntryTitle: entry.targetEntryId == null
                            ? null
                            : current.openEntries
                                .where((c) => c.id == entry.targetEntryId)
                                .map((c) => c.title)
                                .firstOrNull,
                        onSettleItem: !entry.type.isSettlement &&
                                !entry.isItemSettled
                            ? () => _openSettleSheet(
                                  context,
                                  current,
                                  targetEntry: entry,
                                )
                            : null,
                        onEdit: () => _openEntrySheet(
                          context,
                          initialType: entry.type,
                          existingEntry: entry,
                        ),
                        onDelete: () => _confirmDeleteEntry(context, entry),
                      ),
                      const UiSpace.vertical(space: Space.s8),
                    ],
                  if (current.closedPeriods.isNotEmpty) ...[
                    const UiSpace.vertical(space: Space.s12),
                    Row(
                      children: [
                        Expanded(
                          child: UiText.t3(
                            text: AppStrings.personClosedPeriodsTitle,
                            color: ContentColor.first,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BgColor.second,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: BorderColor.divider),
                          ),
                          child: UiText.caption(
                            text:
                                '${JalaliDateUtils.toPersianDigits('${current.closedPeriods.length}')} دوره',
                            color: ContentColor.second,
                          ),
                        ),
                      ],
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

class _EntryFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _EntryFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      label: UiText.caption(
        text: label,
        color: selected ? ContentColor.onPrimary : ContentColor.first,
      ),
      selected: selected,
      selectedColor: BgColor.primary,
      backgroundColor: BgColor.second,
      side: BorderSide(
        color: selected ? BorderColor.primary : BorderColor.divider,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _PersonProfileHeaderCard extends StatelessWidget {
  final PersonDetailEntity detail;
  final String Function(int amount) formatAmount;
  final VoidCallback? onCopyPhone;
  final VoidCallback? onCopyCard;
  final VoidCallback? onCopyIban;
  final VoidCallback? onSettle;
  final VoidCallback onExport;
  final VoidCallback? onClosePeriod;

  const _PersonProfileHeaderCard({
    required this.detail,
    required this.formatAmount,
    required this.onCopyPhone,
    required this.onCopyCard,
    required this.onCopyIban,
    required this.onSettle,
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
      zeroPadding: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1) Compact Identity & Status Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: netBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: UiText.t4(
                    text: person.name.trim().isEmpty
                        ? '؟'
                        : person.name.trim().substring(0, 1),
                    color: netColor,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.t4(
                        text: person.name,
                        color: ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const UiSpace.vertical(space: Space.s2),
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: BgColor.third,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: UiText.tiny(
                              text: person.group.label,
                              color: ContentColor.second,
                            ),
                          ),
                          if (!person.includeInNetWorth)
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: BgColor.warningLight,
                                borderRadius: BorderRadius.circular(6),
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
                const UiSpace.horizontal(space: Space.s6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 100),
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: netBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: UiText.tiny(
                        text: netLabel,
                        color: netColor,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 2) Compact Single-Row Net Balance Strip
            const UiSpace.vertical(space: Space.s8),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: netBg.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    isReceivable
                        ? Icons.trending_up_rounded
                        : isDebt
                            ? Icons.trending_down_rounded
                            : Icons.verified_outlined,
                    size: 16,
                    color: netColor,
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  Expanded(
                    flex: 4,
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        UiText.tiny(
                          text: 'مانده خالص',
                          color: ContentColor.second,
                        ),
                        if (detail.openEntries.isNotEmpty)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: BgColor.second,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: UiText.tiny(
                              text:
                                  '${JalaliDateUtils.toPersianDigits('${detail.openEntries.length}')} ردیف',
                              color: ContentColor.second,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  Flexible(
                    flex: 5,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: UiText.t2(
                          text: formatAmount(net.abs()),
                          color: netColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3) Compact 2-Column Debt/Credit Summary
            if (detail.openEntries.isNotEmpty) ...[
              const UiSpace.vertical(space: Space.s6),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _DetailMetricBox(
                        icon: Icons.arrow_downward_rounded,
                        iconColor: IconColor.danger,
                        bgColor: BgColor.dangerLight,
                        label: 'بدهی‌ها',
                        value: formatAmount(detail.openDebtIncreasesTotal),
                        valueColor: ContentColor.danger,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s6),
                    Expanded(
                      child: _DetailMetricBox(
                        icon: Icons.arrow_upward_rounded,
                        iconColor: IconColor.success,
                        bgColor: BgColor.successLight,
                        label: 'بستانکاری‌ها',
                        value: formatAmount(detail.openCreditIncreasesTotal),
                        valueColor: ContentColor.success,
                      ),
                    ),
                  ],
                ),
              ),
              if (detail.openSettlementsTotal > 0) ...[
                const UiSpace.vertical(space: Space.s6),
                _DetailMetricBox(
                  icon: Icons.task_alt_rounded,
                  iconColor: IconColor.primary,
                  bgColor: BgColor.primaryLight,
                  label: 'تسویه‌های ثبت‌شده',
                  value: formatAmount(detail.openSettlementsTotal),
                  valueColor: ContentColor.primary,
                  horizontal: true,
                ),
              ],
            ],

            // 4) Compact Contact Chips
            if (onCopyPhone != null ||
                onCopyCard != null ||
                onCopyIban != null) ...[
              const UiSpace.vertical(space: Space.s6),
              Wrap(
                spacing: 5,
                runSpacing: 4,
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

            // 5) Slim Aligned Header Actions Row (height: 36)
            const UiSpace.vertical(space: Space.s8),
            Row(
              children: [
                if (onSettle != null) ...[
                  Expanded(
                    child: _LedgerActionButton(
                      height: 36,
                      label: isDebt
                          ? AppStrings.personSettleDebtAction
                          : AppStrings.personSettleReceivableAction,
                      icon: Icons.task_alt_rounded,
                      bgColor: isDebt ? BgColor.primary : BgColor.success,
                      fgColor: isDebt
                          ? ContentColor.onPrimary
                          : ContentColor.onSuccess,
                      onPressed: onSettle,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  _LedgerActionButton(
                    height: 36,
                    label: 'صورت‌حساب',
                    icon: Icons.ios_share_rounded,
                    bgColor: BgColor.primaryLight,
                    fgColor: ContentColor.primary,
                    onPressed: onExport,
                  ),
                ] else if (onClosePeriod != null) ...[
                  Expanded(
                    child: _LedgerActionButton(
                      height: 36,
                      label: AppStrings.personClosePeriodAction,
                      icon: Icons.lock_clock_outlined,
                      bgColor: BgColor.primary,
                      fgColor: ContentColor.onPrimary,
                      onPressed: onClosePeriod,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s6),
                  _LedgerActionButton(
                    height: 36,
                    label: 'صورت‌حساب',
                    icon: Icons.ios_share_rounded,
                    bgColor: BgColor.primaryLight,
                    fgColor: ContentColor.primary,
                    onPressed: onExport,
                  ),
                ] else
                  Expanded(
                    child: _LedgerActionButton(
                      height: 36,
                      label: AppStrings.personExportStatementAction,
                      icon: Icons.ios_share_rounded,
                      bgColor: BgColor.primaryLight,
                      fgColor: ContentColor.primary,
                      onPressed: onExport,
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

class _DetailMetricBox extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color? bgColor;
  final String label;
  final String value;
  final Color valueColor;
  final bool horizontal;

  const _DetailMetricBox({
    required this.icon,
    required this.iconColor,
    this.bgColor,
    required this.label,
    required this.value,
    required this.valueColor,
    this.horizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: horizontal ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor ?? BgColor.third,
        borderRadius: BorderRadius.circular(9),
      ),
      child: horizontal
          ? Row(
              children: [
                Icon(icon, size: 15, color: iconColor),
                const UiSpace.horizontal(space: Space.s6),
                Expanded(
                  child: UiText.tiny(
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
                    child: UiText.t5(text: value, color: valueColor),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 14, color: iconColor),
                    const UiSpace.horizontal(space: Space.s4),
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
                const UiSpace.vertical(space: Space.s4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: UiText.t4(text: value, color: valueColor),
                ),
              ],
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
          horizontal: 6,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: BgColor.third,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: IconColor.primary),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => controller.togglePeriodExpanded(checkpoint.id),
              borderRadius: BorderRadius.circular(10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: BgColor.successLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: IconColor.success,
                    ),
                  ),
                  const UiSpace.horizontal(space: Space.s8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiText.t5(
                          text:
                              'تسویه ${JalaliDateUtils.formatEpoch(checkpoint.settledAt)}',
                          color: ContentColor.first,
                        ),
                        const UiSpace.vertical(space: Space.s2),
                        UiText.tiny(
                          text:
                              '${JalaliDateUtils.toPersianDigits('${checkpoint.entries.length}')} ردیف • گردش دوره: ${controller.formatAmount(checkpoint.totalCreditTurnover)}',
                          color: ContentColor.second,
                        ),
                        if (checkpoint.note != null &&
                            checkpoint.note!.isNotEmpty) ...[
                          const UiSpace.vertical(space: Space.s2),
                          UiText.tiny(
                            text: checkpoint.note!,
                            color: ContentColor.third,
                            maxLines: 2,
                          ),
                        ],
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
              const UiSpace.vertical(space: Space.s10),
              Container(height: 1, color: BorderColor.divider),
              const UiSpace.vertical(space: Space.s6),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: UiOutlinedButton.icon(
                  size: UiSize.small,
                  fitContent: true,
                  borderColor: BorderColor.warning,
                  foregroundColor: ContentColor.warning,
                  icon: Icon(
                    Icons.lock_open_rounded,
                    size: 15,
                    color: IconColor.warning,
                  ),
                  label: UiText.caption(
                    text: isLatest
                        ? AppStrings.personReopenPeriodAction
                        : '${AppStrings.personReopenPeriodAction} (آبشاری)',
                    color: ContentColor.warning,
                  ),
                  onPressed: onReopen,
                ),
              ),
              const UiSpace.vertical(space: Space.s8),
              for (final entry in checkpoint.entries) ...[
                PersonEntryCardWidget(
                  entry: entry,
                  formatAmount: controller.formatAmount,
                  imageStorageService: controller.imageStorageService,
                  linkedAccountName: entry.linkedAccountId == null
                      ? null
                      : controller.accountNameById(entry.linkedAccountId),
                  targetEntryTitle: entry.targetEntryId == null
                      ? null
                      : checkpoint.entries
                          .where((e) => e.id == entry.targetEntryId)
                          .map((e) => e.title)
                          .firstOrNull,
                  readOnly: true,
                ),
                const UiSpace.vertical(space: Space.s8),
              ],
            ],
          ],
        ),
      );
    });
  }
}

class _BottomLedgerActionsBar extends StatelessWidget {
  final int netBalance;
  final bool isSubmitting;
  final ValueChanged<PersonEntryType> onAction;
  final VoidCallback onSettle;

  const _BottomLedgerActionsBar({
    required this.netBalance,
    required this.isSubmitting,
    required this.onAction,
    required this.onSettle,
  });

  @override
  Widget build(BuildContext context) {
    final canSettle = netBalance != 0;
    final isDebt = netBalance < 0;

    return Container(
      decoration: BoxDecoration(
        color: BgColor.bar,
        border: Border(top: BorderSide(color: BorderColor.divider)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _LedgerActionButton(
                label: PersonEntryType.debtIncrease.label,
                icon: Icons.arrow_downward_rounded,
                bgColor: BgColor.dangerLight,
                fgColor: ContentColor.danger,
                borderColor: BorderColor.danger,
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
                borderColor: BorderColor.success,
                onPressed: isSubmitting
                    ? null
                    : () => onAction(PersonEntryType.creditIncrease),
              ),
            ),
            if (canSettle) ...[
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: _LedgerActionButton(
                  label: isDebt
                      ? AppStrings.personSettleDebtAction
                      : AppStrings.personSettleReceivableAction,
                  icon: Icons.task_alt_rounded,
                  bgColor: isDebt ? BgColor.primary : BgColor.success,
                  fgColor: isDebt
                      ? ContentColor.onPrimary
                      : ContentColor.onSuccess,
                  onPressed: isSubmitting ? null : onSettle,
                ),
              ),
            ],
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
  final Color? borderColor;
  final double height;
  final VoidCallback? onPressed;

  const _LedgerActionButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    this.borderColor,
    this.height = 44,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: height,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: borderColor != null
                ? Border.all(color: borderColor!.withValues(alpha: 0.35))
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fgColor),
                const UiSpace.horizontal(space: Space.s4),
                UiText.caption(
                  text: label,
                  color: fgColor,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
