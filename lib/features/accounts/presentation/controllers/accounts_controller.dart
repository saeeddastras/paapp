import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/bulk_delete_accounts_result.dart';
import 'package:paapp/features/accounts/domain/usecases/create_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_all_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_accounts_order_usecase.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

enum AccountsResyncOutcome {
  success,
  permissionDenied,
  unavailable,
  failed,
}

class TargetedSmsAccountInput {
  final String name;
  final String? bankKey;
  final String? cardNumber;
  final String? accountIdentifier;
  final String colorHex;
  final bool includeInTotal;

  const TargetedSmsAccountInput({
    required this.name,
    this.bankKey,
    this.cardNumber,
    this.accountIdentifier,
    this.colorHex = '#1E88E5',
    this.includeInTotal = true,
  });
}

class TargetedSmsSyncResult {
  final AccountsResyncOutcome outcome;
  final int registeredCount;
  final int matchedUpdatedCount;

  const TargetedSmsSyncResult({
    required this.outcome,
    required this.registeredCount,
    required this.matchedUpdatedCount,
  });
}

enum AccountsListFilter {
  all,
  active,
  excluded,
  inactive;

  String get label => switch (this) {
    AccountsListFilter.all => AppStrings.filterAll,
    AccountsListFilter.active => AppStrings.accountsFilterActive,
    AccountsListFilter.excluded => AppStrings.accountsFilterExcluded,
    AccountsListFilter.inactive => AppStrings.accountsFilterInactive,
  };
}

class AccountsController extends GetxController {
  final GetAllAccountsUseCase _getAllAccountsUseCase;
  final CreateAccountUseCase _createAccountUseCase;
  final UpdateAccountUseCase? _updateAccountUseCase;
  final UpdateAccountsOrderUseCase? _updateAccountsOrderUseCase;
  final DeleteAccountUseCase? _deleteAccountUseCase;
  final DeleteAccountsUseCase? _deleteAccountsUseCase;
  final PrivacyService? _privacyService;
  final SmsBalanceSyncService? _smsBalanceSyncService;

  AccountsController({
    required GetAllAccountsUseCase getAllAccountsUseCase,
    required CreateAccountUseCase createAccountUseCase,
    UpdateAccountUseCase? updateAccountUseCase,
    UpdateAccountsOrderUseCase? updateAccountsOrderUseCase,
    DeleteAccountUseCase? deleteAccountUseCase,
    DeleteAccountsUseCase? deleteAccountsUseCase,
    PrivacyService? privacyService,
    SmsBalanceSyncService? smsBalanceSyncService,
  })  : _getAllAccountsUseCase = getAllAccountsUseCase,
        _createAccountUseCase = createAccountUseCase,
        _updateAccountUseCase = updateAccountUseCase,
        _updateAccountsOrderUseCase = updateAccountsOrderUseCase,
        _deleteAccountUseCase = deleteAccountUseCase,
        _deleteAccountsUseCase = deleteAccountsUseCase,
        _privacyService = privacyService,
        _smsBalanceSyncService = smsBalanceSyncService;

  final TextEditingController searchController = TextEditingController();

  final RxList<AccountEntity> accounts = <AccountEntity>[].obs;
  final RxString searchQuery = ''.obs;
  final RxBool isSearchOpen = false.obs;
  final Rx<AccountsListFilter> selectedFilter = AccountsListFilter.all.obs;
  final RxBool isLoading = false.obs;
  final RxBool isReorderMode = false.obs;
  final RxBool isSelectionMode = false.obs;
  final RxSet<int> selectedAccountIds = <int>{}.obs;
  final RxBool isResyncingFromSms = false.obs;
  final Rxn<SmsSyncProgressEntity> resyncProgress =
      Rxn<SmsSyncProgressEntity>();
  final RxnString errorMessage = RxnString();

  Worker? _smsSyncWorker;

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  int get totalIncludedBalance => accounts
      .where((a) => a.includeInTotal && !a.isArchived)
      .fold<int>(0, (sum, a) => sum + a.currentBalance);

  int get activeAccountsCount =>
      accounts.where((a) => !a.isInactiveSmsAccount()).length;

  int get inactiveAccountsCount =>
      accounts.where((a) => a.isInactiveSmsAccount()).length;

  int get excludedAccountsCount =>
      accounts.where((a) => !a.includeInTotal).length;

  List<AccountEntity> get displayedAccounts {
    if (isReorderMode.value || isSelectionMode.value) {
      return accounts;
    }

    final query = CurrencyFormatter.toEnglishDigits(
      searchQuery.value.trim().toLowerCase(),
    );
    final filter = selectedFilter.value;

    return accounts.where((account) {
      final matchesFilter = switch (filter) {
        AccountsListFilter.all => true,
        AccountsListFilter.active => !account.isInactiveSmsAccount(),
        AccountsListFilter.excluded => !account.includeInTotal,
        AccountsListFilter.inactive => account.isInactiveSmsAccount(),
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;

      final nameMatch = account.name.toLowerCase().contains(query);
      final cardMatch = CurrencyFormatter.toEnglishDigits(
        account.cardNumber ?? '',
      ).toLowerCase().contains(query);
      final idMatch = CurrencyFormatter.toEnglishDigits(
        account.accountIdentifier ?? '',
      ).toLowerCase().contains(query);
      return nameMatch || cardMatch || idMatch;
    }).toList();
  }

  bool get areAllAccountsSelected {
    final selectableIds = <int>[
      for (final account in accounts)
        if (account.id != null) account.id!,
    ];
    return selectableIds.isNotEmpty &&
        selectedAccountIds.containsAll(selectableIds);
  }

  @override
  void onInit() {
    super.onInit();
    if (_smsBalanceSyncService != null) {
      _smsSyncWorker = ever<int>(
        _smsBalanceSyncService.syncRevision,
        (_) => loadAccounts(),
      );
    }
    loadAccounts();
  }

  @override
  void onClose() {
    _smsSyncWorker?.dispose();
    searchController.dispose();
    super.onClose();
  }

  void toggleSearch() {
    if (isSearchOpen.value) {
      clearSearch();
      isSearchOpen.value = false;
    } else {
      isSearchOpen.value = true;
    }
  }

  void setSearchQuery(String value) {
    if (searchQuery.value == value) return;
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void setFilter(AccountsListFilter filter) {
    if (selectedFilter.value == filter) return;
    selectedFilter.value = filter;
  }

  List<AccountEntity> _sortAccounts(List<AccountEntity> items) {
    final unsortedActive = <AccountEntity>[];
    final manuallySorted = <AccountEntity>[];
    final unsortedInactive = <AccountEntity>[];

    for (final account in items) {
      if (account.sortOrder > 0) {
        manuallySorted.add(account);
      } else if (account.isInactiveSmsAccount()) {
        unsortedInactive.add(account);
      } else {
        unsortedActive.add(account);
      }
    }

    manuallySorted.sort((a, b) {
      final cmp = a.sortOrder.compareTo(b.sortOrder);
      if (cmp != 0) return cmp;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    unsortedInactive.sort(
      (a, b) => (b.lastSmsSyncEpoch ?? 0).compareTo(a.lastSmsSyncEpoch ?? 0),
    );

    return [...unsortedActive, ...manuallySorted, ...unsortedInactive];
  }

  Future<void> loadAccounts({bool syncSmsFirst = false}) async {
    isLoading.value = true;
    errorMessage.value = null;

    if (syncSmsFirst && _smsBalanceSyncService != null) {
      await _smsBalanceSyncService.syncSilently(force: true);
    }

    final result = await _getAllAccountsUseCase();
    switch (result) {
      case Success(:final data):
        accounts.assignAll(_sortAccounts(data));
        final existingIds = {
          for (final account in accounts)
            if (account.id != null) account.id!,
        };
        selectedAccountIds.removeWhere((id) => !existingIds.contains(id));
        if (accounts.isEmpty && isSelectionMode.value) {
          exitSelectionMode();
        }
        if (accounts.length < 2 && isReorderMode.value) {
          isReorderMode.value = false;
        }
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  void enterSelectionMode({int? initialAccountId}) {
    if (accounts.isEmpty || isResyncingFromSms.value) return;
    isReorderMode.value = false;
    isSearchOpen.value = false;
    clearSearch();
    isSelectionMode.value = true;
    selectedAccountIds.clear();
    if (initialAccountId != null) {
      selectedAccountIds.add(initialAccountId);
    }
  }

  void exitSelectionMode() {
    isSelectionMode.value = false;
    selectedAccountIds.clear();
  }

  void toggleAccountSelection(int accountId) {
    if (!isSelectionMode.value) return;
    if (selectedAccountIds.contains(accountId)) {
      selectedAccountIds.remove(accountId);
    } else {
      selectedAccountIds.add(accountId);
    }
  }

  void toggleSelectAll() {
    if (!isSelectionMode.value) return;
    if (areAllAccountsSelected) {
      selectedAccountIds.clear();
      return;
    }
    selectedAccountIds
      ..clear()
      ..addAll([
        for (final account in accounts)
          if (account.id != null) account.id!,
      ]);
  }

  void toggleReorderMode() {
    if (accounts.length < 2) {
      isReorderMode.value = false;
      return;
    }
    if (!isReorderMode.value) {
      exitSelectionMode();
      isSearchOpen.value = false;
      clearSearch();
    }
    isReorderMode.value = !isReorderMode.value;
  }

  Future<void> reorderAccounts(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= accounts.length) return;
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 || newIndex >= accounts.length || newIndex == oldIndex) {
      return;
    }

    final reordered = List<AccountEntity>.from(accounts);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    await _persistReorderedAccounts(reordered);
  }

  Future<void> moveAccountByStep(int index, int delta) async {
    final target = index + delta;
    if (index < 0 ||
        index >= accounts.length ||
        target < 0 ||
        target >= accounts.length) {
      return;
    }
    final reordered = List<AccountEntity>.from(accounts);
    final moved = reordered.removeAt(index);
    reordered.insert(target, moved);
    await _persistReorderedAccounts(reordered);
  }

  Future<void> _persistReorderedAccounts(List<AccountEntity> reordered) async {
    final withOrder = <AccountEntity>[
      for (var i = 0; i < reordered.length; i++)
        reordered[i].copyWith(sortOrder: i + 1),
    ];
    accounts.assignAll(withOrder);

    final useCase = _updateAccountsOrderUseCase;
    if (useCase == null) return;
    final orderedIds = [
      for (final account in withOrder)
        if (account.id != null) account.id!,
    ];
    await useCase(orderedIds);
  }

  Future<Result<int>> createAccount({
    required String name,
    String? cardNumber,
    String? accountIdentifier,
    String? bankKey,
    String colorHex = '#1E88E5',
    required int initialBalance,
    bool includeInTotal = true,
    bool syncFromSms = false,
  }) async {
    final trimmedCard = cardNumber?.trim();
    final trimmedAccId = accountIdentifier?.trim();
    final trimmedBankKey = bankKey?.trim();

    final result = await _createAccountUseCase(
      AccountEntity(
        name: name.trim(),
        cardNumber:
            (trimmedCard == null || trimmedCard.isEmpty) ? null : trimmedCard,
        accountIdentifier:
            (trimmedAccId == null || trimmedAccId.isEmpty) ? null : trimmedAccId,
        bankKey: (trimmedBankKey == null || trimmedBankKey.isEmpty)
            ? null
            : trimmedBankKey,
        colorHex: colorHex,
        initialBalance: initialBalance,
        currentBalance: initialBalance,
        includeInTotal: includeInTotal,
        isManual: true,
        syncFromSms: syncFromSms,
      ),
    );
    if (result is Success<int>) {
      _smsBalanceSyncService?.notifyAccountsChanged();
      await loadAccounts();
    }
    return result;
  }

  Future<Result<void>> updateAccount({
    required AccountEntity existingAccount,
    required String name,
    String? cardNumber,
    String? accountIdentifier,
    bool updateAccountIdentifier = false,
    String? bankKey,
    bool updateBankKey = false,
    String? colorHex,
    required int balance,
    required bool includeInTotal,
    bool? syncFromSms,
  }) async {
    final useCase = _updateAccountUseCase;
    if (useCase == null) {
      return const Err(ValidationFailure(AppStrings.unexpectedError));
    }
    final nextBankKey = updateBankKey
        ? ((bankKey?.trim().isEmpty ?? true) ? null : bankKey!.trim())
        : existingAccount.bankKey;
    final nextAccountId = updateAccountIdentifier
        ? ((accountIdentifier?.trim().isEmpty ?? true)
            ? null
            : accountIdentifier!.trim())
        : existingAccount.accountIdentifier;
    final updated = AccountEntity(
      id: existingAccount.id,
      name: name.trim(),
      cardNumber:
          cardNumber?.trim().isEmpty ?? true ? null : cardNumber?.trim(),
      initialBalance: existingAccount.initialBalance,
      currentBalance: balance,
      colorHex: colorHex ?? existingAccount.colorHex,
      includeInTotal: includeInTotal,
      isArchived: existingAccount.isArchived,
      isManual: existingAccount.isManual,
      syncFromSms: syncFromSms ?? existingAccount.syncFromSms,
      sortOrder: existingAccount.sortOrder,
      bankKey: nextBankKey,
      accountIdentifier: nextAccountId,
      lastSmsSyncEpoch: existingAccount.lastSmsSyncEpoch,
    );
    final result = await useCase(updated);
    if (result is Success<void>) {
      _smsBalanceSyncService?.notifyAccountsChanged();
      await loadAccounts();
    }
    return result;
  }

  Future<Result<void>> deleteAccount(int accountId) async {
    final useCase = _deleteAccountUseCase;
    if (useCase == null) {
      return const Err(ValidationFailure(AppStrings.unexpectedError));
    }
    final result = await useCase(accountId);
    if (result is Success<void>) {
      _smsBalanceSyncService?.notifyAccountsChanged();
      await loadAccounts();
    }
    return result;
  }

  Future<Result<BulkDeleteAccountsResult>> deleteSelectedAccounts() {
    final ids = selectedAccountIds.toList(growable: false);
    return _deleteAccountsBatch(ids);
  }

  Future<Result<BulkDeleteAccountsResult>> deleteAllAccounts() {
    final ids = [
      for (final account in accounts)
        if (account.id != null) account.id!,
    ];
    return _deleteAccountsBatch(ids);
  }

  Future<Result<BulkDeleteAccountsResult>> _deleteAccountsBatch(
    List<int> accountIds,
  ) async {
    final uniqueIds = accountIds.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) {
      return const Success(
        BulkDeleteAccountsResult(
          deletedCount: 0,
          skippedWithTransactionsCount: 0,
        ),
      );
    }

    late final Result<BulkDeleteAccountsResult> result;
    final bulkUseCase = _deleteAccountsUseCase;
    if (bulkUseCase != null) {
      result = await bulkUseCase(uniqueIds);
    } else if (_deleteAccountUseCase != null) {
      var deletedCount = 0;
      var skippedCount = 0;
      for (final id in uniqueIds) {
        final singleRes = await _deleteAccountUseCase(id);
        if (singleRes is Success<void>) {
          deletedCount++;
        } else {
          skippedCount++;
        }
      }
      result = Success(
        BulkDeleteAccountsResult(
          deletedCount: deletedCount,
          skippedWithTransactionsCount: skippedCount,
        ),
      );
    } else {
      return const Err(ValidationFailure(AppStrings.unexpectedError));
    }

    if (result is Success<BulkDeleteAccountsResult>) {
      if (result.data.deletedCount > 0) {
        _smsBalanceSyncService?.notifyAccountsChanged();
      }
      exitSelectionMode();
      await loadAccounts();
    }
    return result;
  }

  /// Updates kept accounts without deleting them, and adds outside accounts
  /// only if they had a transaction in the last 7 days.
  Future<AccountsResyncOutcome> updateFromSms() async {
    final service = _smsBalanceSyncService;
    if (service == null) {
      await loadAccounts();
      return AccountsResyncOutcome.unavailable;
    }
    if (isResyncingFromSms.value) {
      return AccountsResyncOutcome.unavailable;
    }

    isResyncingFromSms.value = true;
    resyncProgress.value = null;

    try {
      final SmsBalanceSyncSummaryEntity? summary =
          await service.updateAccountsFromSms(
        onProgress: (progress) {
          resyncProgress.value = progress;
        },
      );

      final lastStage = resyncProgress.value?.stage;
      if (lastStage == SmsSyncStage.permissionDenied) {
        return AccountsResyncOutcome.permissionDenied;
      }
      if (summary == null) {
        return AccountsResyncOutcome.failed;
      }

      await loadAccounts();
      return AccountsResyncOutcome.success;
    } finally {
      isResyncingFromSms.value = false;
    }
  }

  /// Saves user-specified accounts (with card/account/bank details) and
  /// scans SMS to match & populate ONLY registered SMS-synced accounts.
  Future<TargetedSmsSyncResult> registerTargetedAccountsAndSync(
    List<TargetedSmsAccountInput> entries,
  ) async {
    var createdCount = 0;
    for (final entry in entries) {
      final res = await _createAccountUseCase(
        AccountEntity(
          name: entry.name.trim(),
          cardNumber: entry.cardNumber,
          accountIdentifier: entry.accountIdentifier,
          bankKey: entry.bankKey,
          colorHex: entry.colorHex,
          initialBalance: 0,
          currentBalance: 0,
          includeInTotal: entry.includeInTotal,
          isManual: true,
          syncFromSms: true,
        ),
      );
      if (res is Success<int>) {
        createdCount++;
      }
    }

    if (createdCount > 0) {
      _smsBalanceSyncService?.notifyAccountsChanged();
      await loadAccounts();
    }

    final syncResult = await syncRegisteredAccountsFromSms();
    return TargetedSmsSyncResult(
      outcome: syncResult.outcome,
      registeredCount: createdCount,
      matchedUpdatedCount: syncResult.matchedUpdatedCount,
    );
  }

  /// Scans SMS and updates ONLY existing accounts with `syncFromSms == true`
  /// without creating any new unsolicited accounts.
  Future<TargetedSmsSyncResult> syncRegisteredAccountsFromSms() async {
    final service = _smsBalanceSyncService;
    if (service == null) {
      await loadAccounts();
      return const TargetedSmsSyncResult(
        outcome: AccountsResyncOutcome.unavailable,
        registeredCount: 0,
        matchedUpdatedCount: 0,
      );
    }
    if (isResyncingFromSms.value) {
      return const TargetedSmsSyncResult(
        outcome: AccountsResyncOutcome.unavailable,
        registeredCount: 0,
        matchedUpdatedCount: 0,
      );
    }

    isResyncingFromSms.value = true;
    resyncProgress.value = null;

    try {
      final SmsBalanceSyncSummaryEntity? summary =
          await service.syncRegisteredAccountsFromSms(
        onProgress: (progress) {
          resyncProgress.value = progress;
        },
      );

      final lastStage = resyncProgress.value?.stage;
      if (lastStage == SmsSyncStage.permissionDenied) {
        return const TargetedSmsSyncResult(
          outcome: AccountsResyncOutcome.permissionDenied,
          registeredCount: 0,
          matchedUpdatedCount: 0,
        );
      }
      if (summary == null) {
        return const TargetedSmsSyncResult(
          outcome: AccountsResyncOutcome.failed,
          registeredCount: 0,
          matchedUpdatedCount: 0,
        );
      }

      await loadAccounts();
      return TargetedSmsSyncResult(
        outcome: AccountsResyncOutcome.success,
        registeredCount: 0,
        matchedUpdatedCount: summary.updatedAccountsCount,
      );
    } finally {
      isResyncingFromSms.value = false;
    }
  }

  /// Clears non-manual accounts without local transactions and rebuilds all
  /// discovered accounts from SMS.
  Future<AccountsResyncOutcome> resyncFromSms() async {
    final service = _smsBalanceSyncService;
    if (service == null) {
      return AccountsResyncOutcome.unavailable;
    }
    if (isResyncingFromSms.value) {
      return AccountsResyncOutcome.unavailable;
    }

    isResyncingFromSms.value = true;
    resyncProgress.value = null;

    try {
      final SmsBalanceSyncSummaryEntity? summary =
          await service.resetAndResyncFromSms(
        onProgress: (progress) {
          resyncProgress.value = progress;
        },
      );

      final lastStage = resyncProgress.value?.stage;
      if (lastStage == SmsSyncStage.permissionDenied) {
        return AccountsResyncOutcome.permissionDenied;
      }
      if (summary == null) {
        return AccountsResyncOutcome.failed;
      }

      await loadAccounts();
      return AccountsResyncOutcome.success;
    } finally {
      isResyncingFromSms.value = false;
    }
  }
}
