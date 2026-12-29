import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_all_recurring_bills_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/pay_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/skip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/toggle_recurring_bill_active_usecase.dart';

class RecurringBillsController extends GetxController {
  final GetAllRecurringBillsUseCase _getAllBillsUseCase;
  final PayBillOccurrenceUseCase _payOccurrenceUseCase;
  final SkipBillOccurrenceUseCase _skipOccurrenceUseCase;
  final ToggleRecurringBillActiveUseCase _toggleActiveUseCase;
  final SyncBillRemindersUseCase _syncRemindersUseCase;
  final GetActiveAccountsUseCase _getActiveAccountsUseCase;
  final ImageStorageService _imageStorageService;
  final PrivacyService? _privacyService;

  RecurringBillsController({
    required GetAllRecurringBillsUseCase getAllBillsUseCase,
    required PayBillOccurrenceUseCase payOccurrenceUseCase,
    required SkipBillOccurrenceUseCase skipOccurrenceUseCase,
    required ToggleRecurringBillActiveUseCase toggleActiveUseCase,
    required SyncBillRemindersUseCase syncRemindersUseCase,
    required GetActiveAccountsUseCase getActiveAccountsUseCase,
    required ImageStorageService imageStorageService,
    PrivacyService? privacyService,
  })  : _getAllBillsUseCase = getAllBillsUseCase,
        _payOccurrenceUseCase = payOccurrenceUseCase,
        _skipOccurrenceUseCase = skipOccurrenceUseCase,
        _toggleActiveUseCase = toggleActiveUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _imageStorageService = imageStorageService,
        _privacyService = privacyService;

  final TextEditingController searchController = TextEditingController();

  List<RecurringBillSummaryEntity> _allBills = [];
  final RxList<RecurringBillSummaryEntity> displayedBills =
      <RecurringBillSummaryEntity>[].obs;
  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;

  final Rx<RecurringBillFilter> selectedFilter = RecurringBillFilter.all.obs;
  final RxString searchQuery = ''.obs;

  final RxInt monthlyTotalExpected = 0.obs;
  final RxInt monthlyPaidTotal = 0.obs;
  final RxInt monthlyRemainingTotal = 0.obs;
  final RxInt overdueBillsCount = 0.obs;
  final RxInt renewalDueCount = 0.obs;
  final RxInt activeBillsCount = 0.obs;
  final RxDouble monthlyProgress = 0.0.obs;

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  @override
  void onInit() {
    super.onInit();
    loadBills();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  Future<void> loadBills() async {
    isLoading.value = true;
    errorMessage.value = null;

    final accountsRes = await _getActiveAccountsUseCase();
    if (accountsRes is Success<List<AccountEntity>>) {
      activeAccounts.assignAll(accountsRes.data);
    }

    final result = await _getAllBillsUseCase();
    switch (result) {
      case Success(:final data):
        _allBills = data;
        _rebuildDerivedState();
        await _syncRemindersUseCase();
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  void setFilter(RecurringBillFilter filter) {
    if (selectedFilter.value == filter) return;
    selectedFilter.value = filter;
    _rebuildDerivedState();
  }

  void setSearchQuery(String value) {
    if (searchQuery.value == value) return;
    searchQuery.value = value;
    _rebuildDerivedState();
  }

  void clearSearch() {
    searchController.clear();
    setSearchQuery('');
  }

  Future<Result<void>> payOccurrence({
    required int occurrenceId,
    required int paidAmount,
    required int paidDateEpoch,
    int? accountId,
    String? trackingCode,
    String? localReceiptSourcePath,
    String? note,
  }) async {
    String? storedPath;
    if (localReceiptSourcePath != null && localReceiptSourcePath.isNotEmpty) {
      storedPath = await _imageStorageService.saveCompressedReceipt(
        localReceiptSourcePath,
      );
    }
    final res = await _payOccurrenceUseCase(
      PayBillOccurrenceParams(
        occurrenceId: occurrenceId,
        paidAmount: paidAmount,
        paidDateEpoch: paidDateEpoch,
        accountId: accountId,
        trackingCode: trackingCode,
        receiptPath: storedPath,
        note: note,
      ),
    );
    if (res is Success<void>) {
      await loadBills();
      _refreshDashboardIfRegistered();
    } else if (storedPath != null) {
      await _imageStorageService.deleteReceipt(storedPath);
    }
    return res;
  }

  Future<Result<void>> skipOccurrence(int occurrenceId) async {
    final res = await _skipOccurrenceUseCase(occurrenceId);
    if (res is Success<void>) {
      await loadBills();
      _refreshDashboardIfRegistered();
    }
    return res;
  }

  Future<Result<void>> toggleBillActive(int billId, bool isActive) async {
    final res = await _toggleActiveUseCase(billId, isActive);
    if (res is Success<void>) {
      await loadBills();
      _refreshDashboardIfRegistered();
    }
    return res;
  }

  void _refreshDashboardIfRegistered() {
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadSummary();
    }
  }

  void _rebuildDerivedState() {
    final today = JalaliDateUtils.todayJalali();
    final currentPeriodKey = JalaliDateUtils.periodKeyFromJalali(today);
    final query = CurrencyFormatter.toEnglishDigits(searchQuery.value.trim())
        .toLowerCase();

    var monthExpectedSum = 0;
    var monthPaidSum = 0;
    var monthRemainingSum = 0;
    var overdueCount = 0;
    var renewDue = 0;
    var activeCount = 0;

    for (final summary in _allBills) {
      final bill = summary.bill;
      if (bill.isActive && !bill.isExpiredAt(today)) {
        activeCount++;
      }
      if (bill.isActive && bill.isRenewalDueAt(today)) {
        renewDue++;
      }
      if (summary.hasOverdueAt(today)) {
        overdueCount++;
      }

      for (final occ in summary.occurrences) {
        if (occ.periodKey == currentPeriodKey) {
          if (occ.isPaid) {
            monthPaidSum += occ.paidAmount;
            monthExpectedSum += occ.paidAmount;
          } else if (occ.isPending) {
            final est = summary.effectiveAmountFor(occ);
            monthRemainingSum += est;
            monthExpectedSum += est;
          }
        } else if (occ.isPending &&
            occ.statusAt(today) == BillOccurrenceDisplayStatus.overdue) {
          // Include overdue past-period pending items in remaining commitment.
          monthRemainingSum += summary.effectiveAmountFor(occ);
        }
      }
    }

    monthlyTotalExpected.value = monthExpectedSum;
    monthlyPaidTotal.value = monthPaidSum;
    monthlyRemainingTotal.value = monthRemainingSum;
    overdueBillsCount.value = overdueCount;
    renewalDueCount.value = renewDue;
    activeBillsCount.value = activeCount;
    monthlyProgress.value = monthExpectedSum > 0
        ? (monthPaidSum / monthExpectedSum).clamp(0.0, 1.0)
        : 0.0;

    final filtered = _allBills.where((summary) {
      final bill = summary.bill;
      final isExpired = bill.isExpiredAt(today);
      final hasOpenCurrent =
          summary.nextPendingOccurrence != null ||
          (summary.currentMonthOccurrenceAt(today)?.isPending ?? false);

      final matchesFilter = switch (selectedFilter.value) {
        RecurringBillFilter.all => true,
        RecurringBillFilter.dueSoon => bill.isActive && hasOpenCurrent,
        RecurringBillFilter.overdue => summary.hasOverdueAt(today),
        RecurringBillFilter.variable => bill.isVariableAmount,
        RecurringBillFilter.inactive => !bill.isActive || isExpired,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      final titleMatch = bill.title.toLowerCase().contains(query);
      final kindMatch = bill.billKind.label.toLowerCase().contains(query);
      final idMatch = (bill.billIdentifier ?? '').toLowerCase().contains(query);
      final noteMatch = (bill.note ?? '').toLowerCase().contains(query);
      return titleMatch || kindMatch || idMatch || noteMatch;
    }).toList();

    displayedBills.assignAll(filtered);
  }
}
