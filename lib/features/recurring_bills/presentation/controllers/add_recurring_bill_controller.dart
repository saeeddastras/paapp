import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/create_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_expense_categories_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_recurring_bill_detail_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_recurring_bill_usecase.dart';
import 'package:shamsi_date/shamsi_date.dart';

class AddRecurringBillController extends GetxController {
  final CreateRecurringBillUseCase _createBillUseCase;
  final UpdateRecurringBillUseCase _updateBillUseCase;
  final GetRecurringBillDetailUseCase _getBillDetailUseCase;
  final SyncBillRemindersUseCase _syncRemindersUseCase;
  final GetActiveAccountsUseCase _getActiveAccountsUseCase;
  final GetAllPersonsUseCase _getAllPersonsUseCase;
  final GetExpenseCategoriesUseCase _getExpenseCategoriesUseCase;

  AddRecurringBillController({
    required CreateRecurringBillUseCase createBillUseCase,
    required UpdateRecurringBillUseCase updateBillUseCase,
    required GetRecurringBillDetailUseCase getBillDetailUseCase,
    required SyncBillRemindersUseCase syncRemindersUseCase,
    required GetActiveAccountsUseCase getActiveAccountsUseCase,
    required GetAllPersonsUseCase getAllPersonsUseCase,
    required GetExpenseCategoriesUseCase getExpenseCategoriesUseCase,
  })  : _createBillUseCase = createBillUseCase,
        _updateBillUseCase = updateBillUseCase,
        _getBillDetailUseCase = getBillDetailUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _getAllPersonsUseCase = getAllPersonsUseCase,
        _getExpenseCategoriesUseCase = getExpenseCategoriesUseCase;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController identifierController = TextEditingController();
  final TextEditingController dueDayController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  final Rx<RecurringBillKind> billKind = RecurringBillKind.utility.obs;
  final Rx<BillingCycle> billingCycle = BillingCycle.monthly.obs;
  final Rx<BillPaymentMethod> paymentMethod = BillPaymentMethod.manual.obs;
  final RxBool isVariableAmount = false.obs;
  final RxBool isActive = true.obs;

  final Rx<Jalali> startJalali = JalaliDateUtils.todayJalali().obs;
  final RxBool hasEndDate = false.obs;
  final Rx<Jalali> endJalali = JalaliDateUtils.addMonthsWithClamping(
    JalaliDateUtils.todayJalali(),
    12,
  ).obs;
  final RxnInt renewalReminderDays = RxnInt(15);

  final RxSet<int> activeMonths = <int>{
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12,
  }.obs;
  final RxSet<int> selectedReminderDays = <int>{2, 0}.obs;

  final RxList<ExpenseCategoryEntity> expenseCategories =
      <ExpenseCategoryEntity>[].obs;
  final RxnInt selectedCategoryId = RxnInt();

  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxnInt selectedAccountId = RxnInt();

  final RxList<PersonEntity> persons = <PersonEntity>[].obs;
  final RxnInt selectedPersonId = RxnInt();

  final RxBool isSubmitting = false.obs;
  final RxBool isLoadingInitial = false.obs;

  RecurringBillEntity? _editingBill;
  bool _manualCategorySelected = false;

  bool get isEditMode => _editingBill != null;

  @override
  void onInit() {
    super.onInit();
    final today = JalaliDateUtils.todayJalali();
    dueDayController.text = today.day.toString();
    isVariableAmount.value = billKind.value.defaultIsVariable;

    final arg = Get.arguments;
    if (arg is RecurringBillSummaryEntity) {
      _applyEditingBill(arg.bill);
    } else if (arg is RecurringBillEntity) {
      _applyEditingBill(arg);
    }

    _loadOptions(billIdToLoad: arg is int ? arg : null);
  }

  @override
  void onClose() {
    titleController.dispose();
    amountController.dispose();
    identifierController.dispose();
    dueDayController.dispose();
    noteController.dispose();
    super.onClose();
  }

  Future<void> _loadOptions({int? billIdToLoad}) async {
    isLoadingInitial.value = true;

    final catsRes = await _getExpenseCategoriesUseCase();
    if (catsRes is Success<List<ExpenseCategoryEntity>>) {
      expenseCategories.assignAll(catsRes.data);
      if (!isEditMode && selectedCategoryId.value == null) {
        _autoSelectMatchingCategory(billKind.value);
      }
    }

    final accRes = await _getActiveAccountsUseCase();
    if (accRes is Success<List<AccountEntity>>) {
      activeAccounts.assignAll(accRes.data);
      if (selectedAccountId.value != null &&
          !accRes.data.any((a) => a.id == selectedAccountId.value)) {
        selectedAccountId.value = null;
      }
    }

    final personRes = await _getAllPersonsUseCase();
    if (personRes is Success<List<PersonEntity>>) {
      persons.assignAll(personRes.data);
      if (selectedPersonId.value != null &&
          !personRes.data.any((p) => p.id == selectedPersonId.value)) {
        selectedPersonId.value = null;
      }
    }

    if (billIdToLoad != null) {
      final detailRes = await _getBillDetailUseCase(billIdToLoad);
      if (detailRes is Success<RecurringBillSummaryEntity>) {
        _applyEditingBill(detailRes.data.bill);
      }
    }

    isLoadingInitial.value = false;
  }

  void _applyEditingBill(RecurringBillEntity bill) {
    _editingBill = bill;
    billKind.value = bill.billKind;
    billingCycle.value = bill.billingCycle;
    paymentMethod.value = bill.paymentMethod;
    isVariableAmount.value = bill.isVariableAmount;
    isActive.value = bill.isActive;
    titleController.text = bill.title;
    amountController.text = bill.defaultAmount > 0
        ? NumberFormat.decimalPattern().format(bill.defaultAmount)
        : '';
    identifierController.text = bill.billIdentifier ?? '';
    dueDayController.text = bill.dueDayOfMonth.toString();
    noteController.text = bill.note ?? '';
    startJalali.value = bill.startJalali;
    if (bill.endJalali != null) {
      hasEndDate.value = true;
      endJalali.value = bill.endJalali!;
    } else {
      hasEndDate.value = false;
    }
    renewalReminderDays.value = bill.renewalReminderDays;
    activeMonths
      ..clear()
      ..addAll(bill.activeMonthsList);
    selectedReminderDays
      ..clear()
      ..addAll(bill.reminderDays);
    selectedCategoryId.value = bill.categoryId;
    _manualCategorySelected = bill.categoryId != null;
    selectedAccountId.value = bill.defaultAccountId;
    selectedPersonId.value = bill.personId;
  }

  void selectKind(RecurringBillKind kind) {
    if (billKind.value == kind) return;
    billKind.value = kind;
    if (!kind.availablePaymentMethods.contains(paymentMethod.value)) {
      paymentMethod.value = kind.availablePaymentMethods.first;
    }
    if (!isEditMode) {
      isVariableAmount.value = kind.defaultIsVariable;
      if (!_manualCategorySelected) {
        _autoSelectMatchingCategory(kind);
      }
    }
  }

  void _autoSelectMatchingCategory(RecurringBillKind kind) {
    if (expenseCategories.isEmpty) return;
    final targetKeyword = switch (kind) {
      RecurringBillKind.housing => 'مسکن',
      RecurringBillKind.utility => 'قبوض',
      RecurringBillKind.subscription => 'اینترنت',
      RecurringBillKind.insurance => 'بیمه',
      RecurringBillKind.educationCommute => 'آموزش',
      RecurringBillKind.other => 'سایر',
    };
    for (final cat in expenseCategories) {
      if (cat.name.contains(targetKeyword)) {
        selectedCategoryId.value = cat.id;
        return;
      }
    }
    selectedCategoryId.value = expenseCategories.first.id;
  }

  void applySuggestedTitle(String title) {
    titleController.text = title;
    if (!isEditMode) {
      if (title.contains('شارژ')) {
        billingCycle.value = BillingCycle.monthly;
        isVariableAmount.value = false;
      } else if (title.contains('برق') ||
          title.contains('گاز') ||
          title.contains('آب')) {
        billingCycle.value = BillingCycle.bimonthly;
        isVariableAmount.value = true;
      } else if (title.contains('بیمه شخص ثالث') || title.contains('بیمه بدنه')) {
        billingCycle.value = BillingCycle.yearly;
        isVariableAmount.value = false;
        hasEndDate.value = true;
      } else if (title.contains('سرویس مدرسه')) {
        selectSchoolYearMonths();
        isVariableAmount.value = false;
      }
    }
  }

  void setBillingCycle(BillingCycle cycle) => billingCycle.value = cycle;

  void setPaymentMethod(BillPaymentMethod method) {
    paymentMethod.value = method;
    if (!method.showsDefaultAccount) {
      selectedAccountId.value = null;
    }
  }

  void setCategoryId(int? id) {
    _manualCategorySelected = true;
    selectedCategoryId.value = id;
  }

  void setStartJalali(Jalali date) {
    startJalali.value = date;
    if (!isEditMode && dueDayController.text.trim().isEmpty) {
      dueDayController.text = date.day.toString();
    }
  }

  void setEndJalali(Jalali date) {
    endJalali.value = date;
  }

  void toggleActiveMonth(int month) {
    if (activeMonths.contains(month)) {
      if (activeMonths.length > 1) {
        activeMonths.remove(month);
      }
    } else {
      activeMonths.add(month);
    }
  }

  void selectAllMonths() {
    activeMonths
      ..clear()
      ..addAll(const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
  }

  void selectSchoolYearMonths() {
    // فروردین، اردیبهشت، خرداد + مهر تا اسفند
    activeMonths
      ..clear()
      ..addAll(const [1, 2, 3, 7, 8, 9, 10, 11, 12]);
  }

  void toggleReminderDay(int day) {
    if (selectedReminderDays.contains(day)) {
      if (selectedReminderDays.length > 1) {
        selectedReminderDays.remove(day);
      }
    } else {
      selectedReminderDays.add(day);
    }
  }

  Future<Result<void>?> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) {
      return null;
    }
    if (isSubmitting.value) return null;

    isSubmitting.value = true;
    try {
      final parsedAmount = CurrencyFormatter.parse(amountController.text) ?? 0;
      final dueDay =
          int.tryParse(CurrencyFormatter.toEnglishDigits(dueDayController.text)) ??
              startJalali.value.day;
      final startEpoch = JalaliDateUtils.epochFromJalali(startJalali.value);
      final endEpoch = hasEndDate.value
          ? JalaliDateUtils.epochFromJalali(endJalali.value)
          : null;
      final reminderDays = selectedReminderDays.toList()
        ..sort((a, b) => b.compareTo(a));
      final monthsMask = RecurringBillEntity.buildMonthsMask(activeMonths);

      final Result<void> result;
      if (isEditMode) {
        result = await _updateBillUseCase(
          UpdateRecurringBillParams(
            billId: _editingBill!.id!,
            title: titleController.text.trim(),
            billKind: billKind.value,
            billIdentifier: billKind.value.supportsIdentifier
                ? identifierController.text.trim()
                : null,
            categoryId: selectedCategoryId.value,
            defaultAmount: parsedAmount,
            isVariableAmount: isVariableAmount.value,
            billingCycle: billingCycle.value,
            dueDayOfMonth: dueDay.clamp(1, 31),
            paymentMethod: paymentMethod.value,
            activeMonthsMask: monthsMask,
            personId: billKind.value.supportsPerson
                ? selectedPersonId.value
                : null,
            defaultAccountId: paymentMethod.value.showsDefaultAccount
                ? selectedAccountId.value
                : null,
            reminderDays: reminderDays,
            renewalReminderDays:
                hasEndDate.value ? renewalReminderDays.value : null,
            startDateEpoch: startEpoch,
            endDateEpoch: endEpoch,
            isActive: isActive.value,
            note: noteController.text.trim(),
          ),
        );
      } else {
        final createRes = await _createBillUseCase(
          CreateRecurringBillParams(
            title: titleController.text.trim(),
            billKind: billKind.value,
            billIdentifier: billKind.value.supportsIdentifier
                ? identifierController.text.trim()
                : null,
            categoryId: selectedCategoryId.value,
            defaultAmount: parsedAmount,
            isVariableAmount: isVariableAmount.value,
            billingCycle: billingCycle.value,
            dueDayOfMonth: dueDay.clamp(1, 31),
            paymentMethod: paymentMethod.value,
            activeMonthsMask: monthsMask,
            personId: billKind.value.supportsPerson
                ? selectedPersonId.value
                : null,
            defaultAccountId: paymentMethod.value.showsDefaultAccount
                ? selectedAccountId.value
                : null,
            reminderDays: reminderDays,
            renewalReminderDays:
                hasEndDate.value ? renewalReminderDays.value : null,
            startDateEpoch: startEpoch,
            endDateEpoch: endEpoch,
            isActive: isActive.value,
            note: noteController.text.trim(),
          ),
        );
        result = switch (createRes) {
          Success() => const Success(null),
          Err(:final failure) => Err(failure),
        };
      }

      if (result is Success<void>) {
        if (Get.isRegistered<NotificationService>() &&
            selectedReminderDays.isNotEmpty) {
          await Get.find<NotificationService>().requestPermissionsIfNeeded();
        }
        await _syncRemindersUseCase();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }
}
