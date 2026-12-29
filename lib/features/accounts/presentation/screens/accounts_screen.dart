import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/bulk_delete_accounts_result.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/accounts/presentation/widgets/account_form_sheet_widget.dart';
import 'package:paapp/features/accounts/presentation/widgets/targeted_sms_accounts_sheet_widget.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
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

enum _AddAccountOption { targeted, syncRegisteredOnly, manual, fromSms }

enum _BulkDeleteMenuAction { multiSelect, deleteAll }

class AccountsScreen extends GetView<AccountsController> {
  final bool isRootTab;

  const AccountsScreen({super.key, this.isRootTab = false});

  Future<void> _openAddAccountChooser(BuildContext context) async {
    if (controller.isResyncingFromSms.value) return;
    final hasSmsAccounts = controller.accounts.any((a) => a.syncFromSms);

    final selected = await UiBottomSheet(
      context,
      title: AppStrings.addAccountTitle,
      showClose: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AddAccountOptionTile(
            icon: Icons.manage_search_rounded,
            title: AppStrings.addAccountTargeted,
            subtitle: AppStrings.addAccountTargetedSubtitle,
            iconColor: IconColor.primary,
            iconBgColor: BgColor.primaryLight,
            onTap: () => Navigator.of(context, rootNavigator: true)
                .pop(_AddAccountOption.targeted),
          ),
          if (hasSmsAccounts) ...[
            const UiSpace.vertical(space: Space.s8),
            _AddAccountOptionTile(
              icon: Icons.sync_lock_rounded,
              title: AppStrings.syncRegisteredOnlyOption,
              subtitle: AppStrings.syncRegisteredOnlySubtitle,
              iconColor: IconColor.success,
              iconBgColor: BgColor.successLight,
              onTap: () => Navigator.of(context, rootNavigator: true)
                  .pop(_AddAccountOption.syncRegisteredOnly),
            ),
          ],
          const UiSpace.vertical(space: Space.s8),
          _AddAccountOptionTile(
            icon: Icons.edit_note_rounded,
            title: AppStrings.addAccountManual,
            subtitle: AppStrings.addAccountManualSubtitle,
            iconColor: IconColor.primary,
            iconBgColor: BgColor.primaryLight,
            onTap: () => Navigator.of(context, rootNavigator: true)
                .pop(_AddAccountOption.manual),
          ),
          const UiSpace.vertical(space: Space.s8),
          _AddAccountOptionTile(
            icon: Icons.sms_outlined,
            title: AppStrings.addAccountFromSms,
            subtitle: AppStrings.addAccountFromSmsSubtitle,
            iconColor: IconColor.accent,
            iconBgColor: BgColor.accentLight,
            onTap: () => Navigator.of(context, rootNavigator: true)
                .pop(_AddAccountOption.fromSms),
          ),
        ],
      ),
    ).show<_AddAccountOption>();

    if (!context.mounted || selected == null) return;

    switch (selected) {
      case _AddAccountOption.targeted:
        await _openTargetedSmsAccountsSetup(context);
      case _AddAccountOption.syncRegisteredOnly:
        await _triggerSyncRegisteredOnly();
      case _AddAccountOption.manual:
        await _openCreateAccountSheet(context);
      case _AddAccountOption.fromSms:
        await _confirmResyncFromSms(context);
    }
  }

  Future<void> _openTargetedSmsAccountsSetup(BuildContext context) async {
    final entries = await showTargetedSmsAccountsSheet(context: context);
    if (entries == null || entries.isEmpty) return;

    final result = await controller.registerTargetedAccountsAndSync(entries);
    _showTargetedSyncFeedback(result, isFromSetup: true);
  }

  Future<void> _triggerSyncRegisteredOnly() async {
    final result = await controller.syncRegisteredAccountsFromSms();
    _showTargetedSyncFeedback(result, isFromSetup: false);
  }

  void _showTargetedSyncFeedback(
    TargetedSmsSyncResult result, {
    required bool isFromSetup,
  }) {
    switch (result.outcome) {
      case AccountsResyncOutcome.success:
        final updatedFa = CurrencyFormatter.toPersianDigits(
          '${result.matchedUpdatedCount}',
        );
        final registeredFa = CurrencyFormatter.toPersianDigits(
          '${result.registeredCount}',
        );
        if (isFromSetup) {
          if (result.matchedUpdatedCount > 0) {
            UiSnackBar.showSuccess(
              '$registeredFa حساب ثبت شد و موجودی $updatedFa حساب از پیامک‌ها پیدا و بروزرسانی شد',
              delay: 180,
            );
          } else {
            UiSnackBar.showSuccess(
              '$registeredFa حساب ثبت شد؛ پیامک تراکنشی مطابق با آن‌ها یافت نشد',
              delay: 180,
            );
          }
        } else {
          if (result.matchedUpdatedCount > 0) {
            UiSnackBar.showSuccess(
              'موجودی $updatedFa حساب ثبت‌شده از پیامک‌ها بروزرسانی شد',
              delay: 180,
            );
          } else {
            UiSnackBar.showSuccess(
              'حساب‌های ثبت‌شده بررسی شدند؛ پیامک جدیدی یافت نشد',
              delay: 180,
            );
          }
        }
      case AccountsResyncOutcome.permissionDenied:
        UiSnackBar.showFailure(
          AppStrings.accountResyncPermissionDenied,
          delay: 180,
        );
      case AccountsResyncOutcome.failed:
        UiSnackBar.showFailure(AppStrings.unexpectedError, delay: 180);
      case AccountsResyncOutcome.unavailable:
        break;
    }
  }

  Future<void> _openCreateAccountSheet(BuildContext context) async {
    final payload = await showAccountFormSheet(context: context);
    if (payload == null) return;

    final res = await controller.createAccount(
      name: payload.name,
      cardNumber: payload.cardNumber,
      accountIdentifier: payload.accountIdentifier,
      bankKey: payload.bankKey,
      colorHex: payload.colorHex,
      initialBalance: payload.balance,
      includeInTotal: payload.includeInTotal,
      syncFromSms: payload.syncFromSms,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.accountCreatedSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _openEditAccountSheet(
    BuildContext context,
    AccountEntity account,
  ) async {
    final payload = await showAccountFormSheet(
      context: context,
      initialAccount: account,
    );
    if (payload == null) return;

    final res = await controller.updateAccount(
      existingAccount: account,
      name: payload.name,
      cardNumber: payload.cardNumber,
      accountIdentifier: payload.accountIdentifier,
      updateAccountIdentifier: true,
      bankKey: payload.bankKey,
      updateBankKey: true,
      colorHex: payload.colorHex,
      balance: payload.balance,
      includeInTotal: payload.includeInTotal,
      syncFromSms: payload.syncFromSms,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.accountUpdatedSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AccountEntity account,
  ) async {
    final accountId = account.id;
    if (accountId == null) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.deleteAccountTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: '${AppStrings.deleteAccountConfirm}\n(${account.name})',
          color: ContentColor.second,
        ),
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
                  backgroundColor: BgColor.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    final res = await controller.deleteAccount(accountId);
                    switch (res) {
                      case Success():
                        UiSnackBar.showSuccess(
                          AppStrings.accountDeletedSuccess,
                          delay: 180,
                        );
                      case Err(:final failure):
                        UiSnackBar.showFailure(failure.message, delay: 180);
                    }
                  },
                  child: UiText.t4(
                    text: AppStrings.delete,
                    color: ContentColor.onPrimary,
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

  void _showBulkDeleteFeedback(Result<BulkDeleteAccountsResult> res) {
    switch (res) {
      case Success(:final data):
        if (data.deletedCount == 0 && data.skippedWithTransactionsCount > 0) {
          UiSnackBar.showFailure(
            AppStrings.accountDeleteHasTransactionsError,
            delay: 180,
          );
          return;
        }
        final deletedStr = CurrencyFormatter.toPersianDigits(
          '${data.deletedCount}',
        );
        if (data.skippedWithTransactionsCount > 0) {
          final skippedStr = CurrencyFormatter.toPersianDigits(
            '${data.skippedWithTransactionsCount}',
          );
          UiSnackBar.showSuccess(
            '$deletedStr حساب حذف شد ($skippedStr حساب به دلیل داشتن تراکنش ثبت‌شده حذف نشد)',
            delay: 180,
          );
        } else if (data.deletedCount > 0) {
          UiSnackBar.showSuccess(
            '$deletedStr حساب با موفقیت حذف شد',
            delay: 180,
          );
        }
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _confirmDeleteSelectedAccounts(BuildContext context) async {
    final count = controller.selectedAccountIds.length;
    if (count == 0) return;

    final countFa = CurrencyFormatter.toPersianDigits('$count');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.deleteSelectedAccountsTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: '${AppStrings.deleteSelectedAccountsConfirm}\n($countFa حساب)',
          color: ContentColor.second,
        ),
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
                  backgroundColor: BgColor.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    final res = await controller.deleteSelectedAccounts();
                    _showBulkDeleteFeedback(res);
                  },
                  child: UiText.t4(
                    text: AppStrings.delete,
                    color: ContentColor.onPrimary,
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

  Future<void> _confirmDeleteAllAccounts(BuildContext context) async {
    if (controller.accounts.isEmpty) return;

    final totalFa = CurrencyFormatter.toPersianDigits(
      '${controller.accounts.length}',
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.deleteAllAccountsTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: '${AppStrings.deleteAllAccountsConfirm}\n($totalFa حساب)',
          color: ContentColor.second,
        ),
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
                  backgroundColor: BgColor.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    final res = await controller.deleteAllAccounts();
                    _showBulkDeleteFeedback(res);
                  },
                  child: UiText.t4(
                    text: AppStrings.delete,
                    color: ContentColor.onPrimary,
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

  Future<void> _triggerUpdateFromSms() async {
    final outcome = await controller.updateFromSms();
    switch (outcome) {
      case AccountsResyncOutcome.success:
        UiSnackBar.showSuccess(AppStrings.accountUpdateSuccess, delay: 180);
      case AccountsResyncOutcome.permissionDenied:
        UiSnackBar.showFailure(
          AppStrings.accountResyncPermissionDenied,
          delay: 180,
        );
      case AccountsResyncOutcome.failed:
        UiSnackBar.showFailure(AppStrings.unexpectedError, delay: 180);
      case AccountsResyncOutcome.unavailable:
        break;
    }
  }

  Future<void> _confirmResyncFromSms(BuildContext context) async {
    if (controller.isResyncingFromSms.value) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.accountResyncConfirmTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: AppStrings.accountResyncConfirmMessage,
          color: ContentColor.second,
        ),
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
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    final outcome = await controller.resyncFromSms();
                    switch (outcome) {
                      case AccountsResyncOutcome.success:
                        UiSnackBar.showSuccess(
                          AppStrings.accountResyncSuccess,
                          delay: 180,
                        );
                      case AccountsResyncOutcome.permissionDenied:
                        UiSnackBar.showFailure(
                          AppStrings.accountResyncPermissionDenied,
                          delay: 180,
                        );
                      case AccountsResyncOutcome.failed:
                        UiSnackBar.showFailure(
                          AppStrings.unexpectedError,
                          delay: 180,
                        );
                      case AccountsResyncOutcome.unavailable:
                        break;
                    }
                  },
                  child: UiText.t4(
                    text: AppStrings.confirm,
                    color: ContentColor.onPrimary,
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

  Future<void> _openAccountDetail(AccountEntity account) async {
    final id = account.id;
    if (id == null) return;
    await Get.toNamed(AppRoutes.accountDetail, arguments: id);
    await controller.loadAccounts();
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: AppStrings.accountsTitle,
          showLeading: !isRootTab,
          actions: [
            Obx(() {
              if (controller.isSelectionMode.value) {
                final allSelected = controller.areAllAccountsSelected;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: controller.toggleSelectAll,
                      tooltip: allSelected
                          ? AppStrings.deselectAll
                          : AppStrings.selectAll,
                      icon: Icon(
                        allSelected
                            ? Icons.deselect_rounded
                            : Icons.select_all_rounded,
                        color: IconColor.primary,
                      ),
                    ),
                    IconButton(
                      onPressed: controller.exitSelectionMode,
                      tooltip: AppStrings.close,
                      icon: Icon(Icons.close_rounded, color: IconColor.first),
                    ),
                  ],
                );
              }

              if (controller.isReorderMode.value) {
                return IconButton(
                  onPressed: controller.isResyncingFromSms.value
                      ? null
                      : controller.toggleReorderMode,
                  tooltip: AppStrings.finishReorder,
                  icon: Icon(Icons.check_rounded, color: IconColor.primary),
                );
              }

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: controller.isResyncingFromSms.value
                        ? null
                        : _triggerUpdateFromSms,
                    tooltip: AppStrings.accountUpdateButton,
                    icon: Icon(Icons.sync_rounded, color: IconColor.first),
                  ),
                  if (controller.accounts.length >= 2)
                    IconButton(
                      onPressed: controller.isResyncingFromSms.value
                          ? null
                          : controller.toggleReorderMode,
                      tooltip: AppStrings.reorderAccountsTooltip,
                      icon: Icon(
                        Icons.swap_vert_rounded,
                        color: IconColor.first,
                      ),
                    ),
                  if (controller.accounts.isNotEmpty)
                    PopupMenuButton<_BulkDeleteMenuAction>(
                      enabled: !controller.isResyncingFromSms.value,
                      tooltip: AppStrings.bulkDeleteMenuTooltip,
                      icon: Icon(
                        Icons.delete_sweep_outlined,
                        color: IconColor.first,
                      ),
                      color: BgColor.second,
                      onSelected: (action) {
                        switch (action) {
                          case _BulkDeleteMenuAction.multiSelect:
                            controller.enterSelectionMode();
                          case _BulkDeleteMenuAction.deleteAll:
                            _confirmDeleteAllAccounts(context);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem<_BulkDeleteMenuAction>(
                          value: _BulkDeleteMenuAction.multiSelect,
                          child: Row(
                            children: [
                              Icon(
                                Icons.checklist_rounded,
                                size: 20,
                                color: IconColor.first,
                              ),
                              const UiSpace.horizontal(space: Space.s8),
                              UiText.t4(
                                text: AppStrings.multiSelectDeleteOption,
                                color: ContentColor.first,
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem<_BulkDeleteMenuAction>(
                          value: _BulkDeleteMenuAction.deleteAll,
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_forever_outlined,
                                size: 20,
                                color: IconColor.danger,
                              ),
                              const UiSpace.horizontal(space: Space.s8),
                              UiText.t4(
                                text: AppStrings.deleteAllAccountsOption,
                                color: ContentColor.danger,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              );
            }),
          ],
        ),
        floatingActionButton: Obx(() {
          if (controller.isReorderMode.value ||
              controller.isSelectionMode.value) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton(
            heroTag: isRootTab ? 'accounts_root_fab' : 'accounts_page_fab',
            backgroundColor: BgColor.primary,
            foregroundColor: ContentColor.onPrimary,
            onPressed: controller.isResyncingFromSms.value
                ? null
                : () => _openAddAccountChooser(context),
            child: const Icon(Icons.add),
          );
        }),
        body: UiContentArea(
          hasScroll: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const UiSpace.vertical(space: Space.s8),
              Obx(() {
                if (!controller.isResyncingFromSms.value) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: _ResyncProgressBanner(
                    progress: controller.resyncProgress.value,
                  ),
                );
              }),
              Obx(() {
                if (!controller.isReorderMode.value) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: _ReorderModeBanner(
                    onFinish: controller.toggleReorderMode,
                  ),
                );
              }),
              Obx(() {
                if (!controller.isSelectionMode.value) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: _SelectionModeBanner(
                    selectedCount: controller.selectedAccountIds.length,
                    totalCount: controller.accounts.length,
                    onDeleteSelected:
                        controller.selectedAccountIds.isEmpty
                            ? null
                            : () => _confirmDeleteSelectedAccounts(context),
                    onDeleteAll: () => _confirmDeleteAllAccounts(context),
                  ),
                );
              }),
              Obx(() {
                if (controller.isReorderMode.value ||
                    controller.isSelectionMode.value ||
                    controller.accounts.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 10),
                  child: _AccountsSummaryHeaderWidget(controller: controller),
                );
              }),
              Obx(() {
                if (controller.isReorderMode.value ||
                    controller.isSelectionMode.value ||
                    controller.accounts.length < 2) {
                  return const SizedBox.shrink();
                }
                final searchOpen = controller.isSearchOpen.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (searchOpen) ...[
                      UiTextField(
                        controller: controller.searchController,
                        hint: AppStrings.accountsSearchHint,
                        onChanged: (v) => controller.setSearchQuery(v ?? ''),
                        suffixIcon: IconButton(
                          onPressed: controller.toggleSearch,
                          icon: Icon(
                            Icons.close_rounded,
                            color: IconColor.second,
                          ),
                        ),
                      ),
                      const UiSpace.vertical(space: Space.s8),
                    ],
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: AccountsListFilter.values.length + 1,
                        separatorBuilder: (_, _) =>
                            const UiSpace.horizontal(space: Space.s6),
                        itemBuilder: (_, index) {
                          if (index == 0) {
                            return ActionChip(
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              avatar: Icon(
                                searchOpen
                                    ? Icons.close_rounded
                                    : Icons.search_rounded,
                                size: 16,
                                color: searchOpen
                                    ? IconColor.onPrimary
                                    : IconColor.primary,
                              ),
                              label: UiText.caption(
                                text: 'جستجو',
                                color: searchOpen
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              backgroundColor:
                                  searchOpen ? BgColor.primary : BgColor.second,
                              side: BorderSide(
                                color: searchOpen
                                    ? BorderColor.primary
                                    : BorderColor.first,
                              ),
                              onPressed: controller.toggleSearch,
                            );
                          }
                          final filter = AccountsListFilter.values[index - 1];
                          final isSelected =
                              controller.selectedFilter.value == filter;
                          return ChoiceChip(
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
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
                              color: isSelected
                                  ? BorderColor.primary
                                  : BorderColor.first,
                            ),
                            onSelected: (_) => controller.setFilter(filter),
                          );
                        },
                      ),
                    ),
                    const UiSpace.vertical(space: Space.s8),
                  ],
                );
              }),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value &&
                      controller.accounts.isEmpty) {
                    return Center(child: UiLoading.medium());
                  }
                  final error = controller.errorMessage.value;
                  if (error != null && controller.accounts.isEmpty) {
                    return Center(
                      child: UiMessageBox.ghost(
                        type: MessageBoxType.error,
                        title: AppStrings.unexpectedError,
                        content: error,
                      ),
                    );
                  }
                  if (controller.accounts.isEmpty) {
                    return EmptyStateWidget(
                      message: 'حساب بانکی ثبت نشده است',
                      actionLabel: AppStrings.addAccountTitle,
                      onAction: () => _openAddAccountChooser(context),
                    );
                  }
                  if (controller.isReorderMode.value) {
                    return ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.only(
                        top: 4,
                        bottom: 24,
                      ),
                      itemCount: controller.accounts.length,
                      onReorder: controller.reorderAccounts,
                      proxyDecorator: (child, index, animation) => Material(
                        color: Colors.transparent,
                        elevation: 6,
                        borderRadius: BorderRadius.circular(16),
                        child: child,
                      ),
                      itemBuilder: (_, index) {
                        final account = controller.accounts[index];
                        return Padding(
                          key: ValueKey('reorder_${account.id ?? index}'),
                          padding: const EdgeInsetsDirectional.only(bottom: 8),
                          child: _AccountListCardWidget(
                            account: account,
                            formattedBalance:
                                controller.formatAmount(account.currentBalance),
                            isReorderMode: true,
                            reorderIndex: index,
                            canMoveUp: index > 0,
                            canMoveDown: index < controller.accounts.length - 1,
                            onMoveUp: () =>
                                controller.moveAccountByStep(index, -1),
                            onMoveDown: () =>
                                controller.moveAccountByStep(index, 1),
                          ),
                        );
                      },
                    );
                  }

                  final visibleAccounts = controller.displayedAccounts;
                  if (visibleAccounts.isEmpty) {
                    return Center(
                      child: UiCard.medium(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 36,
                              color: IconColor.third,
                            ),
                            const UiSpace.vertical(space: Space.s8),
                            UiText.subtitle(
                              text: AppStrings.noFilteredResults,
                              color: ContentColor.second,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final selectionMode = controller.isSelectionMode.value;
                  final selectedIds = controller.selectedAccountIds.toSet();
                  return RefreshIndicator(
                    onRefresh: _triggerUpdateFromSms,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsetsDirectional.only(
                        top: 4,
                        bottom: 88,
                      ),
                      itemCount: visibleAccounts.length,
                      separatorBuilder: (_, _) =>
                          const UiSpace.vertical(space: Space.s8),
                      itemBuilder: (_, index) {
                        final account = visibleAccounts[index];
                        final accountId = account.id;
                        final isSelected =
                            accountId != null && selectedIds.contains(accountId);
                        return _AccountListCardWidget(
                          account: account,
                          formattedBalance:
                              controller.formatAmount(account.currentBalance),
                          isSelectionMode: selectionMode,
                          isSelected: isSelected,
                          onTap: () {
                            if (selectionMode) {
                              if (accountId != null) {
                                controller.toggleAccountSelection(accountId);
                              }
                              return;
                            }
                            _openAccountDetail(account);
                          },
                          onLongPress: selectionMode
                              ? null
                              : () => controller.enterSelectionMode(
                                    initialAccountId: accountId,
                                  ),
                          onEdit: () => _openEditAccountSheet(context, account),
                          onDelete: () =>
                              _confirmDeleteAccount(context, account),
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountsSummaryHeaderWidget extends StatelessWidget {
  final AccountsController controller;

  const _AccountsSummaryHeaderWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    final activeFa = CurrencyFormatter.toPersianDigits(
      '${controller.activeAccountsCount}',
    );
    final totalFa = CurrencyFormatter.toPersianDigits(
      '${controller.accounts.length}',
    );
    final excludedCount = controller.excludedAccountsCount;
    final inactiveCount = controller.inactiveAccountsCount;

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
                      text: AppStrings.totalBalance,
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const UiSpace.vertical(space: Space.s4),
                    UiText.t2(
                      text: controller.formatAmount(
                        controller.totalIncludedBalance,
                      ),
                      color: ContentColor.primary,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Flexible(
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: BgColor.second,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: UiText.caption(
                    text: '$activeFa از $totalFa فعال',
                    color: ContentColor.first,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          if (excludedCount > 0 || inactiveCount > 0) ...[
            const UiSpace.vertical(space: Space.s8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (excludedCount > 0)
                  _HeaderStatPillWidget(
                    text:
                        '${CurrencyFormatter.toPersianDigits('$excludedCount')} خارج از جمع کل',
                    textColor: ContentColor.warning,
                    bgColor: BgColor.warningLight,
                  ),
                if (inactiveCount > 0)
                  _HeaderStatPillWidget(
                    text:
                        '${CurrencyFormatter.toPersianDigits('$inactiveCount')} حساب راکد',
                    textColor: ContentColor.second,
                    bgColor: BgColor.second,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderStatPillWidget extends StatelessWidget {
  final String text;
  final Color textColor;
  final Color bgColor;

  const _HeaderStatPillWidget({
    required this.text,
    required this.textColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: UiText.caption(text: text, color: textColor, maxLines: 1),
    );
  }
}

class _SelectionModeBanner extends StatelessWidget {
  final int selectedCount;
  final int totalCount;
  final VoidCallback? onDeleteSelected;
  final VoidCallback onDeleteAll;

  const _SelectionModeBanner({
    required this.selectedCount,
    required this.totalCount,
    required this.onDeleteSelected,
    required this.onDeleteAll,
  });

  @override
  Widget build(BuildContext context) {
    final selectedFa = CurrencyFormatter.toPersianDigits('$selectedCount');
    final totalFa = CurrencyFormatter.toPersianDigits('$totalCount');

    return UiCard.small(
      color: BgColor.primaryLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiText.caption(
            text: '$selectedFa از $totalFa حساب انتخاب‌شده',
            color: ContentColor.first,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
          const UiSpace.vertical(space: Space.s8),
          Row(
            children: [
              Expanded(
                child: UiFilledButton(
                  size: UiSize.small,
                  fitContent: true,
                  backgroundColor: BgColor.danger,
                  onPressed: onDeleteSelected,
                  child: UiText.t5(
                    text: AppStrings.deleteSelectedAccounts,
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiOutlinedButton(
                  size: UiSize.small,
                  fitContent: true,
                  onPressed: onDeleteAll,
                  child: UiText.t5(
                    text: AppStrings.deleteAllAccountsOption,
                    color: ContentColor.danger,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReorderModeBanner extends StatelessWidget {
  final VoidCallback onFinish;

  const _ReorderModeBanner({required this.onFinish});

  @override
  Widget build(BuildContext context) {
    return UiCard.small(
      color: BgColor.primaryLight,
      child: Row(
        children: [
          Icon(Icons.swap_vert_rounded, color: IconColor.primary, size: 20),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: UiText.caption(
              text: AppStrings.reorderAccountsHint,
              color: ContentColor.first,
              maxLines: 2,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          UiTextButton(
            size: UiSize.small,
            onPressed: onFinish,
            child: UiText.t5(
              text: AppStrings.finishReorder,
              color: ContentColor.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddAccountOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color iconBgColor;
  final VoidCallback onTap;

  const _AddAccountOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.iconBgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return UiCard.medium(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const UiSpace.horizontal(space: Space.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.t4(
                  text: title,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
                const UiSpace.vertical(space: Space.s2),
                UiText.caption(
                  text: subtitle,
                  color: ContentColor.second,
                  maxLines: 2,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Icon(
            Icons.chevron_left_rounded,
            color: IconColor.second,
          ),
        ],
      ),
    );
  }
}

class _ResyncProgressBanner extends StatelessWidget {
  final SmsSyncProgressEntity? progress;

  const _ResyncProgressBanner({required this.progress});

  String _stageText(SmsSyncStage? stage) {
    return switch (stage) {
      SmsSyncStage.checkingPermission => AppStrings.smsSyncCheckingPermission,
      SmsSyncStage.countingMessages => AppStrings.smsSyncCountingMessages,
      SmsSyncStage.scanningMessages => AppStrings.smsSyncScanningMessages,
      SmsSyncStage.savingAccounts => AppStrings.smsSyncSavingAccounts,
      SmsSyncStage.completed => AppStrings.smsSyncCompleted,
      SmsSyncStage.permissionDenied => AppStrings.smsSyncPermissionDeniedTitle,
      null => AppStrings.smsSyncScanningMessages,
    };
  }

  @override
  Widget build(BuildContext context) {
    final pct = progress?.percentage ?? 0;
    final val = progress?.progress.clamp(0.0, 1.0) ?? 0.0;
    final pctLabel = '${CurrencyFormatter.toPersianDigits('$pct')}٪';

    return UiCard.medium(
      color: BgColor.primaryLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: UiText.caption(
                  text: _stageText(progress?.stage),
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              UiText.caption(
                text: pctLabel,
                color: ContentColor.primary,
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: val > 0 ? val : null,
              minHeight: 6,
              backgroundColor: BgColor.third,
              valueColor: AlwaysStoppedAnimation<Color>(BgColor.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountListCardWidget extends StatelessWidget {
  final AccountEntity account;
  final String formattedBalance;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isReorderMode;
  final int reorderIndex;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  const _AccountListCardWidget({
    required this.account,
    required this.formattedBalance,
    this.onTap,
    this.onLongPress,
    this.onEdit,
    this.onDelete,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.isReorderMode = false,
    this.reorderIndex = 0,
    this.canMoveUp = false,
    this.canMoveDown = false,
    this.onMoveUp,
    this.onMoveDown,
  });

  Color _parseAccountColor() {
    final raw = account.colorHex.replaceFirst('#', '');
    final parsed = int.tryParse(raw, radix: 16);
    if (parsed == null) return ContentColor.primary;
    return Color(raw.length <= 6 ? (0xFF000000 | parsed) : parsed);
  }

  @override
  Widget build(BuildContext context) {
    final isInactive = account.isInactiveSmsAccount();
    final accentColor = isInactive ? IconColor.third : _parseAccountColor();
    final subtitleText = account.cardNumber != null
        ? CurrencyFormatter.toPersianDigits(account.cardNumber!)
        : (account.accountIdentifier != null
            ? 'حساب: ${CurrencyFormatter.toPersianDigits(account.accountIdentifier!)}'
            : null);

    return GestureDetector(
      onLongPress: onLongPress,
      child: UiCard.medium(
        onTap: isReorderMode ? null : onTap,
        color: isSelected
            ? BgColor.primaryLight
            : (isInactive ? BgColor.third : null),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isSelectionMode)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: Checkbox(
                      value: isSelected,
                      onChanged: (_) => onTap?.call(),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else if (isReorderMode)
                  ReorderableDragStartListener(
                    index: reorderIndex,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Icon(
                        Icons.drag_handle_rounded,
                        color: IconColor.primary,
                        size: 22,
                      ),
                    ),
                  ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    account.cardNumber != null
                        ? Icons.credit_card_rounded
                        : Icons.account_balance_rounded,
                    color: accentColor,
                    size: 20,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.t4(
                        text: account.name,
                        color:
                            isInactive ? ContentColor.second : ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      if (subtitleText != null) ...[
                        const UiSpace.vertical(space: Space.s2),
                        UiText.caption(
                          text: subtitleText,
                          color: ContentColor.second,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UiText.t4(
                        text: formattedBalance,
                        color: isInactive
                            ? ContentColor.second
                            : ContentColor.primary,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      if (!isSelectionMode) ...[
                        const UiSpace.vertical(space: Space.s4),
                        if (isReorderMode)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: canMoveUp ? onMoveUp : null,
                                tooltip: AppStrings.moveAccountUp,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 19,
                                  color: canMoveUp
                                      ? IconColor.primary
                                      : IconColor.third,
                                ),
                              ),
                              const UiSpace.horizontal(space: Space.s4),
                              IconButton(
                                onPressed: canMoveDown ? onMoveDown : null,
                                tooltip: AppStrings.moveAccountDown,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 19,
                                  color: canMoveDown
                                      ? IconColor.primary
                                      : IconColor.third,
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: onEdit,
                                tooltip: AppStrings.edit,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: IconColor.second,
                                ),
                              ),
                              const UiSpace.horizontal(space: Space.s4),
                              IconButton(
                                onPressed: onDelete,
                                tooltip: AppStrings.delete,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 19,
                                  color: IconColor.danger,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (isInactive || !account.includeInTotal) ...[
              const UiSpace.vertical(space: Space.s8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isInactive) const _InactiveAccountBadge(),
                  if (!account.includeInTotal)
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: BgColor.second,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: UiText.caption(
                        text: AppStrings.accountsFilterExcluded,
                        color: ContentColor.warning,
                        maxLines: 1,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InactiveAccountBadge extends StatelessWidget {
  const _InactiveAccountBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: BgColor.warningLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.history_toggle_off_rounded,
            size: 13,
            color: IconColor.warning,
          ),
          const UiSpace.horizontal(space: Space.s4),
          Flexible(
            child: UiText.caption(
              text: AppStrings.accountInactiveBadge,
              color: ContentColor.warning,
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
