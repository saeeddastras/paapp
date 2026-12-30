import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/usecases/get_all_installment_plans_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';

class InstallmentsController extends GetxController {
  final GetAllInstallmentPlansUseCase _getAllPlansUseCase;
  final SyncInstallmentRemindersUseCase _syncRemindersUseCase;
  final PrivacyService? _privacyService;

  InstallmentsController({
    required GetAllInstallmentPlansUseCase getAllPlansUseCase,
    required SyncInstallmentRemindersUseCase syncRemindersUseCase,
    PrivacyService? privacyService,
  })  : _getAllPlansUseCase = getAllPlansUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _privacyService = privacyService;

  final TextEditingController searchController = TextEditingController();

  List<InstallmentPlanSummaryEntity> _allPlans = [];
  final RxList<InstallmentPlanSummaryEntity> displayedPlans =
      <InstallmentPlanSummaryEntity>[].obs;
  final Rx<InstallmentPlanFilter> selectedFilter =
      InstallmentPlanFilter.all.obs;
  final RxString searchQuery = ''.obs;

  final RxInt totalRemainingDebt = 0.obs;
  final RxInt totalReceivedLoanAmount = 0.obs;
  final RxInt totalPlansCount = 0.obs;
  final RxInt activePlansCount = 0.obs;
  final RxInt totalInstallmentsCount = 0.obs;
  final RxInt paidInstallmentsCount = 0.obs;
  final RxInt overduePlansCount = 0.obs;
  final RxInt bankPlansCount = 0.obs;
  final RxInt nonBankPlansCount = 0.obs;
  final RxInt storeBnplPlansCount = 0.obs;
  final RxDouble overallProgress = 0.0.obs;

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
    loadPlans();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  Future<void> loadPlans() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getAllPlansUseCase();
    switch (result) {
      case Success(:final data):
        _allPlans = data;
        _rebuildDerivedState();
        await _syncRemindersUseCase();
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  void setFilter(InstallmentPlanFilter filter) {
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

  void _rebuildDerivedState() {
    final today = JalaliDateUtils.todayJalali();
    final query = CurrencyFormatter.toEnglishDigits(searchQuery.value.trim())
        .toLowerCase();

    var remainingSum = 0;
    var receivedLoanSum = 0;
    var plansCount = 0;
    var activeCount = 0;
    var installmentsTotal = 0;
    var installmentsPaid = 0;
    var paidOrWaivedSum = 0;
    var totalInstallmentsAmountSum = 0;
    var overdueCount = 0;
    var bankCount = 0;
    var nonBankCount = 0;
    var storeCount = 0;

    for (final summary in _allPlans) {
      final plan = summary.plan;
      if (!plan.isCancelled) {
        plansCount++;
        installmentsTotal += summary.totalCount;
        installmentsPaid += summary.paidCount;
        if (plan.principalAmount != null && plan.principalAmount! > 0) {
          receivedLoanSum += plan.principalAmount!;
        }
        if (!summary.isAllSettled) {
          activeCount++;
          remainingSum += summary.totalRemaining;
        }
        paidOrWaivedSum += summary.totalPaid + summary.totalWaived;
        totalInstallmentsAmountSum +=
            summary.totalPaid + summary.totalWaived + summary.totalRemaining;
        if (summary.hasOverdueAt(today)) {
          overdueCount++;
        }

        switch (plan.category) {
          case InstallmentCategory.bankLoan:
            bankCount++;
          case InstallmentCategory.personalInstallment:
            nonBankCount++;
          case InstallmentCategory.storeBnpl:
            storeCount++;
        }
      }
    }

    totalRemainingDebt.value = remainingSum;
    totalReceivedLoanAmount.value = receivedLoanSum;
    totalPlansCount.value = plansCount;
    activePlansCount.value = activeCount;
    totalInstallmentsCount.value = installmentsTotal;
    paidInstallmentsCount.value = installmentsPaid;
    overduePlansCount.value = overdueCount;
    bankPlansCount.value = bankCount;
    nonBankPlansCount.value = nonBankCount;
    storeBnplPlansCount.value = storeCount;
    overallProgress.value = totalInstallmentsAmountSum > 0
        ? (paidOrWaivedSum / totalInstallmentsAmountSum).clamp(0.0, 1.0)
        : 0.0;

    final filtered = _allPlans.where((summary) {
      final plan = summary.plan;
      final matchesFilter = switch (selectedFilter.value) {
        InstallmentPlanFilter.all => true,
        InstallmentPlanFilter.bank => plan.isBankLoan,
        InstallmentPlanFilter.nonBank => plan.isNonBank,
        InstallmentPlanFilter.storeBnpl => plan.isStoreBnpl,
        InstallmentPlanFilter.overdue =>
          !plan.isCancelled && summary.hasOverdueAt(today),
        InstallmentPlanFilter.completed => summary.isAllSettled,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      final titleMatch = plan.title.toLowerCase().contains(query);
      final providerMatch = plan.providerName.toLowerCase().contains(query);
      final subMatch =
          (plan.subType?.label ?? '').toLowerCase().contains(query);
      final refMatch = (plan.referenceCode ?? '').toLowerCase().contains(query);
      final noteMatch = (plan.note ?? '').toLowerCase().contains(query);
      final sayadiMatch = summary.installments.any(
        (inst) => (inst.chequeSayadiId ?? '').toLowerCase().contains(query),
      );
      return titleMatch ||
          providerMatch ||
          subMatch ||
          refMatch ||
          noteMatch ||
          sayadiMatch;
    }).toList();

    displayedPlans.assignAll(filtered);
  }
}
