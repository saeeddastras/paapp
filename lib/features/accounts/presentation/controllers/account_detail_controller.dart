import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_transaction_activity_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_account_monthly_report_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_account_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

enum AccountActivityFilter {
  all,
  deposits,
  withdrawals;

  String get label => switch (this) {
        AccountActivityFilter.all => AppStrings.filterAll,
        AccountActivityFilter.deposits => AppStrings.filterDeposits,
        AccountActivityFilter.withdrawals => AppStrings.filterWithdrawals,
      };
}

class AccountDetailController extends GetxController {
  final GetAccountMonthlyReportUseCase _getMonthlyReportUseCase;
  final UpdateAccountUseCase _updateAccountUseCase;
  final DeleteAccountUseCase _deleteAccountUseCase;
  final SmsBalanceSyncService? _smsBalanceSyncService;
  final int? _initialAccountId;

  AccountDetailController({
    required GetAccountMonthlyReportUseCase getMonthlyReportUseCase,
    required UpdateAccountUseCase updateAccountUseCase,
    required DeleteAccountUseCase deleteAccountUseCase,
    SmsBalanceSyncService? smsBalanceSyncService,
    int? initialAccountId,
  })  : _getMonthlyReportUseCase = getMonthlyReportUseCase,
        _updateAccountUseCase = updateAccountUseCase,
        _deleteAccountUseCase = deleteAccountUseCase,
        _smsBalanceSyncService = smsBalanceSyncService,
        _initialAccountId = initialAccountId;

  final Rxn<AccountMonthlyReportEntity> report =
      Rxn<AccountMonthlyReportEntity>();
  final Rxn<AccountEntity> account = Rxn<AccountEntity>();
  final RxList<AccountTransactionActivityEntity> filteredActivities =
      <AccountTransactionActivityEntity>[].obs;
  final Rx<AccountActivityFilter> selectedFilter =
      AccountActivityFilter.all.obs;
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  int? _accountId;

  @override
  void onInit() {
    super.onInit();
    final arg = _initialAccountId ?? Get.arguments;
    if (arg is int) {
      _accountId = arg;
      loadReport();
    } else {
      errorMessage.value = AppStrings.accountNotFoundError;
    }
  }

  Future<void> loadReport() async {
    final id = _accountId;
    if (id == null) return;

    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getMonthlyReportUseCase(id, days: 30);
    switch (result) {
      case Success(:final data):
        report.value = data;
        account.value = data.account;
        _rebuildDerivedState();
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  void selectFilter(AccountActivityFilter filter) {
    if (selectedFilter.value == filter) return;
    selectedFilter.value = filter;
    _rebuildDerivedState();
  }

  void _rebuildDerivedState() {
    final all = report.value?.transactions ?? const [];
    final filter = selectedFilter.value;
    final visible = switch (filter) {
      AccountActivityFilter.all => all,
      AccountActivityFilter.deposits =>
        all.where((e) => e.isDeposit).toList(growable: false),
      AccountActivityFilter.withdrawals =>
        all.where((e) => !e.isDeposit).toList(growable: false),
    };
    filteredActivities.assignAll(visible);
  }

  Future<Result<void>> updateCurrentAccount({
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
    final current = account.value;
    if (current == null) {
      return const Err(ValidationFailure(AppStrings.accountNotFoundError));
    }
    final nextBankKey = updateBankKey
        ? ((bankKey?.trim().isEmpty ?? true) ? null : bankKey!.trim())
        : current.bankKey;
    final nextAccountId = updateAccountIdentifier
        ? ((accountIdentifier?.trim().isEmpty ?? true)
            ? null
            : accountIdentifier!.trim())
        : current.accountIdentifier;
    final updated = AccountEntity(
      id: current.id,
      name: name.trim(),
      cardNumber: cardNumber?.trim().isEmpty ?? true ? null : cardNumber!.trim(),
      initialBalance: current.initialBalance,
      currentBalance: balance,
      colorHex: colorHex ?? current.colorHex,
      includeInTotal: includeInTotal,
      isArchived: current.isArchived,
      isManual: current.isManual,
      syncFromSms: syncFromSms ?? current.syncFromSms,
      sortOrder: current.sortOrder,
      bankKey: nextBankKey,
      accountIdentifier: nextAccountId,
      lastSmsSyncEpoch: current.lastSmsSyncEpoch,
    );
    final res = await _updateAccountUseCase(updated);
    if (res is Success<void>) {
      _smsBalanceSyncService?.notifyAccountsChanged();
      await loadReport();
    }
    return res;
  }

  Future<Result<void>> deleteCurrentAccount() async {
    final id = account.value?.id ?? _accountId;
    if (id == null) {
      return const Err(ValidationFailure(AppStrings.accountNotFoundError));
    }
    final res = await _deleteAccountUseCase(id);
    if (res is Success<void>) {
      _smsBalanceSyncService?.notifyAccountsChanged();
    }
    return res;
  }
}
