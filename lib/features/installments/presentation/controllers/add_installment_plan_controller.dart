import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';
import 'package:paapp/features/installments/domain/services/jalali_schedule_generator.dart';
import 'package:paapp/features/installments/domain/usecases/create_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_plan_usecase.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:shamsi_date/shamsi_date.dart';

class AddInstallmentPlanController extends GetxController {
  final CreateInstallmentPlanUseCase _createPlanUseCase;
  final UpdateInstallmentPlanUseCase? _updatePlanUseCase;
  final SyncInstallmentRemindersUseCase _syncRemindersUseCase;
  final SyncChequeRemindersUseCase? _syncChequeRemindersUseCase;
  final GetActiveAccountsUseCase? _getActiveAccountsUseCase;
  final GetAllPersonsUseCase? _getAllPersonsUseCase;

  AddInstallmentPlanController({
    required CreateInstallmentPlanUseCase createPlanUseCase,
    UpdateInstallmentPlanUseCase? updatePlanUseCase,
    required SyncInstallmentRemindersUseCase syncRemindersUseCase,
    SyncChequeRemindersUseCase? syncChequeRemindersUseCase,
    GetActiveAccountsUseCase? getActiveAccountsUseCase,
    GetAllPersonsUseCase? getAllPersonsUseCase,
  })  : _createPlanUseCase = createPlanUseCase,
        _updatePlanUseCase = updatePlanUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _syncChequeRemindersUseCase = syncChequeRemindersUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _getAllPersonsUseCase = getAllPersonsUseCase;

  static const List<String> commonIranianBanks = [
    'بانک ملت',
    'بانک ملی',
    'بانک سپه',
    'بانک صادرات',
    'بانک تجارت',
    'بانک رسالت',
    'بلوبانک',
    'بانک مهر ایران',
  ];

  static const List<String> commonBnplPlatforms = [
    'اسنپ‌پی',
    'دیجی‌پی',
    'ازکی‌وام',
    'تارا',
    'ونسی',
  ];

  static const List<int> availableReminderOffsets = [7, 3, 1, 0];

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController providerController = TextEditingController();
  final TextEditingController principalAmountController =
      TextEditingController();
  final TextEditingController downPaymentController = TextEditingController();
  final TextEditingController upfrontFeeController = TextEditingController();
  final TextEditingController interestRateController = TextEditingController();
  final TextEditingController totalAmountController = TextEditingController();
  final TextEditingController installmentAmountController =
      TextEditingController();
  final TextEditingController countController =
      TextEditingController(text: '12');
  final TextEditingController paidCountController =
      TextEditingController(text: '0');
  final TextEditingController customDaysController =
      TextEditingController(text: '30');
  final TextEditingController referenceCodeController = TextEditingController();
  final TextEditingController penaltyRateController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  final Rx<InstallmentCategory> category = InstallmentCategory.bankLoan.obs;
  final Rx<InstallmentSubType> subType = InstallmentSubType.bankGeneral.obs;
  final Rx<InstallmentPaymentMethod> paymentMethod =
      InstallmentPaymentMethod.autoDebit.obs;
  final RxnInt selectedAccountId = RxnInt();
  final RxnInt selectedPersonId = RxnInt();

  final Rx<InstallmentIntervalType> intervalType =
      InstallmentIntervalType.monthly.obs;
  final Rx<Jalali> firstDueJalali = JalaliDateUtils.todayJalali().obs;
  final Rxn<Jalali> disbursementJalali = Rxn<Jalali>();
  final RxBool hasDisbursementDate = false.obs;
  final RxInt totalCountValue = 12.obs;
  final RxInt paidCountValue = 0.obs;
  final RxBool anchorDateIsFirstUnpaid = true.obs;
  final RxList<int> selectedReminderDays = <int>[3, 1, 0].obs;
  final RxList<PlanGuaranteeEntity> guarantees = <PlanGuaranteeEntity>[].obs;
  final RxMap<int, String> serialSayadiByNumber = <int, String>{}.obs;
  final RxList<GeneratedInstallmentRow> previewRows =
      <GeneratedInstallmentRow>[].obs;

  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxList<PersonEntity> persons = <PersonEntity>[].obs;

  final RxnInt liveRealCost = RxnInt();
  final RxnDouble liveRealCostPercent = RxnDouble();
  final RxnDouble parsedInterestRate = RxnDouble();
  final RxnInt parsedPrincipalAmount = RxnInt();
  final RxBool depositLoanPrincipalToAccount = false.obs;
  final RxnInt depositLoanAccountId = RxnInt();
  final RxBool autoCreateCheques = true.obs;
  final RxBool isSayadRegistered = true.obs;

  final RxBool isSubmitting = false.obs;
  bool _isUpdatingAmounts = false;
  bool _hasUserPickedPaymentMethod = false;
  final NumberFormat _decimalFormatter = NumberFormat.decimalPattern();

  InstallmentPlanEntity? _editingPlan;
  InstallmentPlanSummaryEntity? _editingSummary;
  Jalali? _initialEditDueJalali;
  final RxBool hasEditDueDateChanged = false.obs;
  bool get isEditMode => _editingPlan != null;
  InstallmentPlanEntity? get editingPlan => _editingPlan;
  InstallmentPlanSummaryEntity? get editingSummary => _editingSummary;

  @override
  void onInit() {
    super.onInit();
    _initFromArguments();
    _loadReferenceData();
    if (!isEditMode) {
      recalculatePreview();
    }
  }

  void _initFromArguments() {
    final arg = Get.arguments;
    InstallmentPlanSummaryEntity? summary;
    if (arg is InstallmentPlanSummaryEntity) {
      summary = arg;
    } else if (arg is Map && arg['editSummary'] is InstallmentPlanSummaryEntity) {
      summary = arg['editSummary'] as InstallmentPlanSummaryEntity;
    }
    if (summary == null) return;

    final plan = summary.plan;
    _editingSummary = summary;
    _editingPlan = plan;
    _hasUserPickedPaymentMethod = true;

    category.value = plan.category;
    subType.value = plan.effectiveSubType;
    paymentMethod.value = plan.paymentMethod;
    titleController.text = plan.title;
    providerController.text = plan.providerName;
    selectedPersonId.value = plan.personId;
    selectedAccountId.value = plan.defaultAccountId;

    if (plan.principalAmount != null && plan.principalAmount! > 0) {
      principalAmountController.text =
          _decimalFormatter.format(plan.principalAmount);
      parsedPrincipalAmount.value = plan.principalAmount;
    } else {
      parsedPrincipalAmount.value = null;
    }
    if (plan.downPayment != null && plan.downPayment! > 0) {
      downPaymentController.text = _decimalFormatter.format(plan.downPayment);
    }
    if (plan.upfrontFee != null && plan.upfrontFee! > 0) {
      upfrontFeeController.text = _decimalFormatter.format(plan.upfrontFee);
    }
    if (plan.interestRate != null) {
      interestRateController.text = _formatDouble(plan.interestRate!);
      parsedInterestRate.value = plan.interestRate;
    }
    if (plan.disbursementDate != null) {
      hasDisbursementDate.value = true;
      disbursementJalali.value =
          JalaliDateUtils.jalaliFromEpoch(plan.disbursementDate!);
    }

    totalAmountController.text = _decimalFormatter.format(plan.totalAmount);
    countController.text = plan.totalCount.toString();
    totalCountValue.value = plan.totalCount;
    paidCountController.text = summary.paidCount.toString();
    paidCountValue.value = summary.paidCount;
    intervalType.value = plan.intervalType;
    final nextOpen = summary.nextOpenInstallment;
    if (nextOpen != null) {
      final initialDue = JalaliDateUtils.jalaliFromEpoch(nextOpen.dueDate);
      firstDueJalali.value = initialDue;
      _initialEditDueJalali = initialDue;
      hasEditDueDateChanged.value = false;
    } else {
      _initialEditDueJalali = null;
      hasEditDueDateChanged.value = false;
    }

    referenceCodeController.text = plan.referenceCode ?? '';
    if (plan.penaltyRate != null) {
      penaltyRateController.text = _formatDouble(plan.penaltyRate!);
    }
    selectedReminderDays.assignAll(plan.reminderDays);
    guarantees.assignAll(plan.effectiveGuarantees);
    noteController.text = plan.note ?? '';
    recalculateLiveCost();
  }

  Future<void> _loadReferenceData() async {
    if (_getActiveAccountsUseCase != null) {
      final accRes = await _getActiveAccountsUseCase();
      if (accRes case Success(:final data)) {
        activeAccounts.assignAll(data);
        if (selectedAccountId.value != null &&
            !data.any((a) => a.id == selectedAccountId.value)) {
          selectedAccountId.value = null;
        }
        if (depositLoanAccountId.value != null &&
            !data.any((a) => a.id == depositLoanAccountId.value)) {
          depositLoanAccountId.value = null;
        }
      }
    }
    if (_getAllPersonsUseCase != null) {
      final personsRes = await _getAllPersonsUseCase();
      if (personsRes case Success(:final data)) {
        persons.assignAll(data);
        if (selectedPersonId.value != null &&
            !data.any((p) => p.id == selectedPersonId.value)) {
          selectedPersonId.value = null;
        }
      }
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    providerController.dispose();
    principalAmountController.dispose();
    downPaymentController.dispose();
    upfrontFeeController.dispose();
    interestRateController.dispose();
    totalAmountController.dispose();
    installmentAmountController.dispose();
    countController.dispose();
    paidCountController.dispose();
    customDaysController.dispose();
    referenceCodeController.dispose();
    penaltyRateController.dispose();
    noteController.dispose();
    super.onClose();
  }

  void setCategory(InstallmentCategory value) {
    if (category.value == value) return;
    category.value = value;
    final nextSub = value.defaultSubType;
    subType.value = nextSub;

    if (!isEditMode && !_hasUserPickedPaymentMethod) {
      paymentMethod.value = nextSub.defaultPaymentMethod;
    } else if (!value.availablePaymentMethods.contains(paymentMethod.value)) {
      paymentMethod.value = nextSub.defaultPaymentMethod;
    }
    if (value.isStoreBnpl) {
      depositLoanPrincipalToAccount.value = false;
    }
    recalculateLiveCost();
  }

  void setSubType(InstallmentSubType value) {
    if (subType.value == value) return;
    subType.value = value;
    if (!isEditMode && !_hasUserPickedPaymentMethod) {
      paymentMethod.value = value.defaultPaymentMethod;
    }
    recalculateLiveCost();
  }

  void setPaymentMethod(InstallmentPaymentMethod value) {
    _hasUserPickedPaymentMethod = true;
    paymentMethod.value = value;
  }

  void selectQuickProvider(String name) {
    providerController.text = name;
  }

  void setDefaultAccount(int? accountId) {
    selectedAccountId.value = accountId;
    if (depositLoanAccountId.value == null && accountId != null) {
      depositLoanAccountId.value = accountId;
    }
  }

  void toggleDepositLoanPrincipal(bool enabled) {
    depositLoanPrincipalToAccount.value = enabled;
    if (enabled && depositLoanAccountId.value == null) {
      depositLoanAccountId.value = selectedAccountId.value ??
          (activeAccounts.isNotEmpty ? activeAccounts.first.id : null);
    }
  }

  void setDepositLoanAccount(int? accountId) {
    depositLoanAccountId.value = accountId;
  }

  void toggleAutoCreateCheques(bool enabled) {
    autoCreateCheques.value = enabled;
  }

  void toggleSayadRegistered(bool enabled) {
    isSayadRegistered.value = enabled;
  }

  void setPerson(int? personId) {
    selectedPersonId.value = personId;
  }

  void setIntervalType(InstallmentIntervalType value) {
    intervalType.value = value;
    recalculatePreview();
  }

  void setFirstDueDate(DateTime dateTime) {
    firstDueJalali.value = Jalali.fromDateTime(dateTime);
    recalculatePreview();
  }

  void setFirstDueJalali(Jalali jalali) {
    firstDueJalali.value = jalali;
    if (isEditMode && _initialEditDueJalali != null) {
      hasEditDueDateChanged.value =
          JalaliDateUtils.compareJalaliDay(jalali, _initialEditDueJalali!) != 0;
    }
    recalculatePreview();
  }

  void toggleDisbursementDate(bool enabled) {
    hasDisbursementDate.value = enabled;
    if (enabled && disbursementJalali.value == null) {
      disbursementJalali.value = JalaliDateUtils.todayJalali();
    }
  }

  void setDisbursementDate(DateTime dateTime) {
    disbursementJalali.value = Jalali.fromDateTime(dateTime);
  }

  void setDisbursementJalali(Jalali jalali) {
    disbursementJalali.value = jalali;
  }

  void setAnchorDateMode(bool isFirstUnpaid) {
    if (anchorDateIsFirstUnpaid.value == isFirstUnpaid) return;
    anchorDateIsFirstUnpaid.value = isFirstUnpaid;
    recalculatePreview();
  }

  void toggleReminderOffset(int offset) {
    if (selectedReminderDays.contains(offset)) {
      selectedReminderDays.remove(offset);
    } else {
      selectedReminderDays.add(offset);
      selectedReminderDays.sort((a, b) => b.compareTo(a));
    }
  }

  void addGuarantee(PlanGuaranteeEntity guarantee) {
    guarantees.add(guarantee);
  }

  void removeGuaranteeAt(int index) {
    if (index >= 0 && index < guarantees.length) {
      guarantees.removeAt(index);
    }
  }

  void setSerialSayadiMap(Map<int, String?> map) {
    final next = <int, String>{};
    for (final entry in map.entries) {
      final norm = InstallmentPlanSanitizer.normalizeSayadiId(entry.value);
      if (norm != null) {
        next[entry.key] = norm;
      }
    }
    serialSayadiByNumber.assignAll(next);
    recalculatePreview();
  }

  int get registeredSayadiCount => previewRows
      .where((r) => (r.chequeSayadiId ?? '').trim().isNotEmpty)
      .length;

  void applySuggestedPenaltyRate() {
    final interest = parsedInterestRate.value;
    if (interest == null || interest <= 0) return;
    penaltyRateController.text = _formatDouble(interest + 6.0);
  }

  void onInterestRateChanged(String? val) {
    final norm = CurrencyFormatter.toEnglishDigits((val ?? '').trim());
    parsedInterestRate.value = norm.isEmpty ? null : double.tryParse(norm);
  }

  void onPrincipalOrFeeChanged(String? _) {
    final parsed = CurrencyFormatter.parse(principalAmountController.text);
    parsedPrincipalAmount.value = parsed;
    if (parsed == null || parsed <= 0) {
      depositLoanPrincipalToAccount.value = false;
    }
    recalculateLiveCost();
  }

  void onInstallmentAmountChanged(String? _) {
    if (_isUpdatingAmounts) return;
    final instAmount = CurrencyFormatter.parse(installmentAmountController.text);
    final count = _parsedCount;
    if (instAmount != null && instAmount > 0 && count > 0) {
      _isUpdatingAmounts = true;
      totalAmountController.text = _decimalFormatter.format(instAmount * count);
      _isUpdatingAmounts = false;
    }
    recalculatePreview();
  }

  void onCountChanged(String? _) {
    if (_isUpdatingAmounts) return;
    final instAmount = CurrencyFormatter.parse(installmentAmountController.text);
    final total = CurrencyFormatter.parse(totalAmountController.text);
    final count = _parsedCount;
    totalCountValue.value = count;
    if (count > 0) {
      _isUpdatingAmounts = true;
      if (instAmount != null && instAmount > 0) {
        totalAmountController.text =
            _decimalFormatter.format(instAmount * count);
      } else if (total != null && total > 0) {
        installmentAmountController.text =
            _decimalFormatter.format(total ~/ count);
      }
      _isUpdatingAmounts = false;
    }
    recalculatePreview();
  }

  void onPaidCountChanged(String? _) {
    paidCountValue.value = _parsedPaidCount;
    recalculatePreview();
  }

  void onTotalAmountChanged(String? _) {
    if (_isUpdatingAmounts) return;
    final total = CurrencyFormatter.parse(totalAmountController.text);
    final count = _parsedCount;
    if (total != null && total > 0 && count > 0) {
      _isUpdatingAmounts = true;
      installmentAmountController.text =
          _decimalFormatter.format(total ~/ count);
      _isUpdatingAmounts = false;
    }
    recalculatePreview();
  }

  int get _parsedCount {
    final normalized = CurrencyFormatter.toEnglishDigits(countController.text);
    return int.tryParse(normalized.trim()) ?? 0;
  }

  int get _parsedPaidCount {
    final normalized =
        CurrencyFormatter.toEnglishDigits(paidCountController.text).trim();
    if (normalized.isEmpty) return 0;
    return int.tryParse(normalized) ?? -1;
  }

  int get _parsedCustomDays {
    final normalized =
        CurrencyFormatter.toEnglishDigits(customDaysController.text);
    final parsed = int.tryParse(normalized.trim()) ?? 30;
    return parsed > 0 ? parsed : 30;
  }

  void recalculateLiveCost() {
    final principal = CurrencyFormatter.parse(principalAmountController.text);
    final totalRepay = isEditMode
        ? _editingPlan?.totalAmount
        : CurrencyFormatter.parse(totalAmountController.text);
    final down = subType.value.supportsDownPayment
        ? (CurrencyFormatter.parse(downPaymentController.text) ?? 0)
        : 0;
    final fee = subType.value.supportsUpfrontFee
        ? (CurrencyFormatter.parse(upfrontFeeController.text) ?? 0)
        : 0;

    if (principal == null ||
        principal <= 0 ||
        totalRepay == null ||
        totalRepay <= 0) {
      liveRealCost.value = null;
      liveRealCostPercent.value = null;
      return;
    }

    final cost = (totalRepay + down + fee) - principal;
    liveRealCost.value = cost;
    liveRealCostPercent.value = (cost / principal) * 100.0;
  }

  void recalculatePreview() {
    if (isEditMode) {
      recalculateLiveCost();
      return;
    }

    final count = _parsedCount;
    final paidCount = _parsedPaidCount;
    final instAmount = CurrencyFormatter.parse(installmentAmountController.text);
    final totalAmount = CurrencyFormatter.parse(totalAmountController.text);

    if (count <= 0 ||
        count > 360 ||
        paidCount < 0 ||
        paidCount > count ||
        instAmount == null ||
        instAmount <= 0) {
      previewRows.clear();
      recalculateLiveCost();
      return;
    }

    final rows = JalaliScheduleGenerator.generate(
      totalCount: count,
      installmentAmount: instAmount,
      totalAmount: totalAmount,
      firstDueDate: firstDueJalali.value,
      intervalType: intervalType.value,
      customIntervalDays: _parsedCustomDays,
      initialPaidCount: paidCount,
      anchorDateIsFirstUnpaid: anchorDateIsFirstUnpaid.value,
      sayadiByInstallmentNumber: serialSayadiByNumber,
    );
    previewRows.assignAll(rows);
    recalculateLiveCost();
  }

  Future<Result<int>?> submit() async {
    if (isSubmitting.value) return null;
    if (!(formKey.currentState?.validate() ?? false)) return null;

    final principal = CurrencyFormatter.parse(principalAmountController.text);
    final downPayment = CurrencyFormatter.parse(downPaymentController.text);
    final upfrontFee = CurrencyFormatter.parse(upfrontFeeController.text);
    final interestRaw = CurrencyFormatter.toEnglishDigits(
      interestRateController.text.trim(),
    );
    final interestRate =
        interestRaw.isEmpty ? null : double.tryParse(interestRaw);
    final penaltyRaw = CurrencyFormatter.toEnglishDigits(
      penaltyRateController.text.trim(),
    );
    final penaltyRate =
        penaltyRaw.isEmpty ? null : double.tryParse(penaltyRaw);
    final disbEpoch =
        (hasDisbursementDate.value && disbursementJalali.value != null)
            ? JalaliDateUtils.epochFromJalali(disbursementJalali.value!)
            : null;

    if (isEditMode) {
      final updateUseCase = _updatePlanUseCase;
      final editing = _editingPlan;
      if (updateUseCase == null || editing?.id == null) return null;

      isSubmitting.value = true;
      try {
        final res = await updateUseCase(
          UpdateInstallmentPlanParams(
            planId: editing!.id!,
            category: category.value,
            subType: subType.value,
            paymentMethod: paymentMethod.value,
            title: titleController.text.trim(),
            providerName: providerController.text.trim(),
            personId: selectedPersonId.value,
            principalAmount: principal,
            downPayment: downPayment,
            upfrontFee: upfrontFee,
            interestRate: interestRate,
            disbursementDate: disbEpoch,
            defaultAccountId: selectedAccountId.value,
            guarantees: guarantees.toList(),
            referenceCode: referenceCodeController.text.trim(),
            penaltyRate: penaltyRate,
            reminderDays: selectedReminderDays.toList(),
            note: noteController.text.trim(),
            rescheduleFirstOpenDueDateEpoch:
                (hasEditDueDateChanged.value && _initialEditDueJalali != null)
                    ? JalaliDateUtils.epochFromJalali(firstDueJalali.value)
                    : null,
          ),
        );
        switch (res) {
          case Success():
            if (Get.isRegistered<NotificationService>() &&
                selectedReminderDays.isNotEmpty) {
              await Get.find<NotificationService>()
                  .requestPermissionsIfNeeded();
            }
            await _syncRemindersUseCase();
            if (hasEditDueDateChanged.value) {
              await _syncChequeRemindersUseCase?.call();
            }
            return Success(editing.id!);
          case Err(:final failure):
            return Err(failure);
        }
      } finally {
        isSubmitting.value = false;
      }
    }

    recalculatePreview();
    final rows = previewRows.toList();
    final count = _parsedCount;
    final paidCount = _parsedPaidCount;
    final totalAmount = rows.fold<int>(0, (s, r) => s + r.amount);

    final canDepositLoan = !category.value.isStoreBnpl &&
        principal != null &&
        principal > 0 &&
        depositLoanPrincipalToAccount.value;
    final depositAccId = canDepositLoan
        ? (depositLoanAccountId.value ?? selectedAccountId.value)
        : null;

    isSubmitting.value = true;
    try {
      final result = await _createPlanUseCase(
        CreateInstallmentPlanParams(
          category: category.value,
          subType: subType.value,
          paymentMethod: paymentMethod.value,
          title: titleController.text.trim(),
          providerName: providerController.text.trim(),
          personId: selectedPersonId.value,
          principalAmount: principal,
          downPayment: downPayment,
          upfrontFee: upfrontFee,
          interestRate: interestRate,
          disbursementDate: disbEpoch,
          defaultAccountId: selectedAccountId.value,
          totalAmount: totalAmount,
          totalCount: count,
          initialPaidCount: paidCount,
          guarantees: guarantees.toList(),
          referenceCode: referenceCodeController.text.trim(),
          intervalType: intervalType.value,
          penaltyRate: penaltyRate,
          reminderDays: selectedReminderDays.toList(),
          note: noteController.text.trim(),
          depositLoanPrincipalToAccount: canDepositLoan && depositAccId != null,
          depositLoanAccountId: depositAccId,
          autoCreateCheques:
              paymentMethod.value.isCheque && autoCreateCheques.value,
          isSayadRegistered: isSayadRegistered.value,
          scheduleRows: rows,
        ),
      );
      if (result is Success<int>) {
        if (Get.isRegistered<NotificationService>() &&
            selectedReminderDays.isNotEmpty) {
          await Get.find<NotificationService>().requestPermissionsIfNeeded();
        }
        await _syncRemindersUseCase();
        if (paymentMethod.value.isCheque && autoCreateCheques.value) {
          await _syncChequeRemindersUseCase?.call();
        }
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  String _formatDouble(double val) {
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toString();
  }
}
