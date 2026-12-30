import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_pages.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_transaction_activity_entity.dart';
import 'package:paapp/features/accounts/domain/entities/bulk_delete_accounts_result.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/create_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_account_monthly_report_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_all_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_account_usecase.dart';
import 'package:paapp/features/accounts/presentation/controllers/account_detail_controller.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:paapp/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_reminder_scheduler.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/cheques/domain/usecases/bounce_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/create_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/delete_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/pass_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/revert_cheque_to_pending_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/update_cheque_usecase.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/cheques/presentation/widgets/add_edit_cheque_sheet_widget.dart';
import 'package:paapp/features/cheques/presentation/widgets/pass_cheque_sheet_widget.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:paapp/features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:paapp/features/dashboard/presentation/widgets/reminder_diagnostics_sheet_widget.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';
import 'package:paapp/features/installments/domain/usecases/add_plan_attachment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/create_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/delete_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/delete_plan_attachment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/early_settle_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_all_installment_plans_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_installment_payments_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_installment_plan_detail_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_plan_attachments_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/pay_installment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/rollback_installment_payment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/undo_early_settlement_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_amount_usecase.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:paapp/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:paapp/features/installments/presentation/controllers/add_installment_plan_controller.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/installments/presentation/controllers/plan_detail_controller.dart';
import 'package:paapp/features/installments/presentation/screens/add_installment_plan_screen.dart';
import 'package:paapp/features/installments/presentation/screens/installments_screen.dart';
import 'package:paapp/features/installments/presentation/screens/plan_detail_screen.dart';
import 'package:paapp/features/installments/presentation/widgets/early_settlement_sheet_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/edit_installment_sheet_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/installment_payment_sheet_widget.dart';
import 'package:paapp/features/installments/presentation/widgets/serial_cheques_sheet_widget.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/entities/person_linked_commitment_entity.dart';
import 'package:paapp/features/persons/domain/entities/settlement_checkpoint_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_reminder_scheduler.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/close_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_person_detail_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/reopen_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_usecase.dart';
import 'package:paapp/features/persons/presentation/controllers/person_detail_controller.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';
import 'package:paapp/features/persons/presentation/screens/person_detail_screen.dart';
import 'package:paapp/features/persons/presentation/screens/persons_screen.dart';
import 'package:paapp/features/persons/presentation/widgets/add_edit_person_entry_sheet_widget.dart';
import 'package:paapp/features/persons/presentation/widgets/add_edit_person_sheet_widget.dart';
import 'package:paapp/features/persons/presentation/widgets/settle_person_sheet_widget.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/bill_reminder_scheduler.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/add_bill_attachment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/create_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_bill_attachment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_all_recurring_bills_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_bill_attachments_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_expense_categories_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_recurring_bill_detail_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/pay_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/renew_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/rollback_bill_occurrence_payment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/skip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/toggle_recurring_bill_active_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/unskip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_bill_occurrence_amount_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/add_recurring_bill_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bill_detail_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/screens/add_recurring_bill_screen.dart';
import 'package:paapp/features/recurring_bills/presentation/screens/recurring_bill_detail_screen.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/bill_payment_sheet_widget.dart';
import 'package:paapp/features/recurring_bills/presentation/widgets/renew_bill_sheet_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/ui_theme.dart';

class _NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<void> syncInstallmentReminders(
    List<InstallmentPlanSummaryEntity> plans,
  ) async {}
}

class _NoopBillReminderScheduler implements BillReminderScheduler {
  @override
  Future<void> syncBillReminders(
    List<RecurringBillSummaryEntity> bills,
  ) async {}
}

class _FakeRecurringBillRepo implements RecurringBillRepository {
  List<RecurringBillSummaryEntity> _buildBills() {
    final today = JalaliDateUtils.todayJalali();
    final prevMonth = JalaliDateUtils.addMonthsWithClamping(today, -1);
    final soonEnd = JalaliDateUtils.addDays(today, 10);

    return [
      RecurringBillSummaryEntity(
        bill: RecurringBillEntity(
          id: 1,
          title: 'اجاره آپارتمان و پارکینگ با عنوان طولانی برای تست سرریز',
          billKind: RecurringBillKind.housing,
          defaultAmount: 18500000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: 1,
          paymentMethod: BillPaymentMethod.manual,
          personId: 1,
          defaultAccountId: 1,
          renewalReminderDays: 15,
          startDate: JalaliDateUtils.epochFromJalali(prevMonth),
          endDate: JalaliDateUtils.epochFromJalali(soonEnd),
          isActive: true,
          note: 'تمدید سالانه با مالک',
          createdAt: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
        occurrences: [
          BillOccurrenceEntity(
            id: 11,
            billId: 1,
            periodKey: JalaliDateUtils.periodKeyFromJalali(today),
            dueDate: JalaliDateUtils.epochFromJalali(
              JalaliDateUtils.addDays(today, -4),
            ),
            expectedAmount: 18500000,
            status: BillOccurrenceStatus.pending,
          ),
          BillOccurrenceEntity(
            id: 10,
            billId: 1,
            periodKey: JalaliDateUtils.periodKeyFromJalali(prevMonth),
            dueDate: JalaliDateUtils.epochFromJalali(prevMonth),
            expectedAmount: 18500000,
            paidAmount: 18500000,
            status: BillOccurrenceStatus.paid,
            paidDate: JalaliDateUtils.epochFromJalali(prevMonth),
            trackingCode: '882211',
          ),
        ],
      ),
      RecurringBillSummaryEntity(
        bill: RecurringBillEntity(
          id: 2,
          title: 'قبض برق مصرفی منزل',
          billKind: RecurringBillKind.utility,
          billIdentifier: '991122334455',
          defaultAmount: 650000,
          isVariableAmount: true,
          billingCycle: BillingCycle.bimonthly,
          dueDayOfMonth: today.day,
          paymentMethod: BillPaymentMethod.autoDebit,
          defaultAccountId: 1,
          startDate: JalaliDateUtils.epochFromJalali(prevMonth),
          isActive: true,
          createdAt: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
        occurrences: [
          BillOccurrenceEntity(
            id: 21,
            billId: 2,
            periodKey: JalaliDateUtils.periodKeyFromJalali(today),
            dueDate: JalaliDateUtils.epochFromJalali(today),
            expectedAmount: 0,
            status: BillOccurrenceStatus.pending,
          ),
          BillOccurrenceEntity(
            id: 20,
            billId: 2,
            periodKey: JalaliDateUtils.periodKeyFromJalali(prevMonth),
            dueDate: JalaliDateUtils.epochFromJalali(prevMonth),
            expectedAmount: 0,
            paidAmount: 780000,
            status: BillOccurrenceStatus.paid,
            paidDate: JalaliDateUtils.epochFromJalali(prevMonth),
          ),
        ],
      ),
      RecurringBillSummaryEntity(
        bill: RecurringBillEntity(
          id: 3,
          title: 'سرویس مدرسه (۹ ماه تحصیلی)',
          billKind: RecurringBillKind.educationCommute,
          defaultAmount: 3200000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: 5,
          activeMonthsMask: RecurringBillEntity.buildMonthsMask(
            [1, 2, 3, 7, 8, 9, 10, 11, 12],
          ),
          startDate: JalaliDateUtils.epochFromJalali(prevMonth),
          isActive: true,
          createdAt: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
        occurrences: [
          BillOccurrenceEntity(
            id: 31,
            billId: 3,
            periodKey: JalaliDateUtils.periodKeyFromJalali(today),
            dueDate: JalaliDateUtils.epochFromJalali(
              JalaliDateUtils.addDays(today, 5),
            ),
            expectedAmount: 3200000,
            status: BillOccurrenceStatus.skipped,
            note: 'تعطیلات',
          ),
        ],
      ),
    ];
  }

  @override
  Future<Result<List<RecurringBillSummaryEntity>>> getAllBillSummaries() async =>
      Success(_buildBills());

  @override
  Future<Result<RecurringBillSummaryEntity>> getBillDetail(int billId) async =>
      Success(_buildBills().firstWhere((b) => b.bill.id == billId));

  @override
  Future<Result<int>> generateOccurrencesForMonth(
    Jalali targetMonth, {
    bool includeNextMonthForWindow = false,
  }) async =>
      const Success(0);

  @override
  Future<Result<int>> createBill(CreateRecurringBillParams params) async =>
      const Success(10);

  @override
  Future<Result<void>> updateBill(UpdateRecurringBillParams params) async =>
      const Success(null);

  @override
  Future<Result<int>> renewBill(RenewRecurringBillParams params) async =>
      const Success(11);

  @override
  Future<Result<void>> toggleBillActive(int billId, bool isActive) async =>
      const Success(null);

  @override
  Future<Result<List<String>>> deleteBill(int billId) async =>
      const Success([]);

  @override
  Future<Result<void>> payOccurrence(PayBillOccurrenceParams params) async =>
      const Success(null);

  @override
  Future<Result<String?>> rollbackOccurrencePayment(int occurrenceId) async =>
      const Success(null);

  @override
  Future<Result<void>> skipOccurrence(int occurrenceId, {String? note}) async =>
      const Success(null);

  @override
  Future<Result<void>> unskipOccurrence(int occurrenceId) async =>
      const Success(null);

  @override
  Future<Result<void>> updateOccurrenceExpectedAmount({
    required int occurrenceId,
    required int newExpectedAmount,
    String? note,
  }) async =>
      const Success(null);

  @override
  Future<Result<List<ExpenseCategoryEntity>>> getExpenseCategories() async =>
      const Success([
        ExpenseCategoryEntity(id: 1, name: 'مسکن و اجاره', iconName: 'home', colorHex: '#4E73DF'),
        ExpenseCategoryEntity(id: 2, name: 'قبوض انرژی و مخابرات', iconName: 'bolt', colorHex: '#F6C23E'),
      ]);

  @override
  Future<Result<List<PlanAttachmentEntity>>> getBillAttachments(int billId) async =>
      Success([
        PlanAttachmentEntity(
          id: 1,
          billId: billId,
          kind: PlanAttachmentKind.contract,
          title: 'قرارداد اجاره ۱۴۰۵',
          filePath: '/tmp/nonexistent_contract.webp',
          createdAt: 1700000000000,
        ),
      ]);

  @override
  Future<Result<int>> addBillAttachment({
    required int billId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) async =>
      const Success(2);

  @override
  Future<Result<void>> deleteBillAttachment(int attachmentId) async =>
      const Success(null);
}

RecurringBillsController _createFakeBillsController(
  _FakeRecurringBillRepo billRepo,
  _FakeAccountRepo accountRepo, {
  PrivacyService? privacyService,
}) {
  return RecurringBillsController(
    getAllBillsUseCase: GetAllRecurringBillsUseCase(billRepo),
    payOccurrenceUseCase: PayBillOccurrenceUseCase(billRepo),
    skipOccurrenceUseCase: SkipBillOccurrenceUseCase(billRepo),
    toggleActiveUseCase: ToggleRecurringBillActiveUseCase(billRepo),
    syncRemindersUseCase: SyncBillRemindersUseCase(
      billRepo,
      _NoopBillReminderScheduler(),
    ),
    getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
    imageStorageService: Get.find<ImageStorageService>(),
    privacyService: privacyService,
  );
}

class _FakeInstallmentRepo implements InstallmentRepository {
  bool returnEmpty = false;

  List<InstallmentPlanSummaryEntity> _buildSummaries() {
    final today = JalaliDateUtils.todayJalali();
    final pastDue =
        JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, -120));
    final todayDue = JalaliDateUtils.epochFromJalali(today);
    final futureDue =
        JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 20));

    return [
      InstallmentPlanSummaryEntity(
        plan: const InstallmentPlanEntity(
          id: 1,
          category: InstallmentCategory.bankLoan,
          title: 'وام مسکن و تعمیرات منزل بسیار طولانی برای تست سرریز',
          providerName: 'بانک مسکن شعبه مرکزی',
          totalAmount: 199999200,
          totalCount: 12,
          guaranteeType: GuaranteeType.guarantor,
          guarantorName: 'محمدرضا حسینی',
          referenceCode: 'REF-1405-987654321',
          penaltyRate: 18,
          createdAt: 1700000000000,
        ),
        installments: [
          InstallmentEntity(
            id: 101,
            planId: 1,
            installmentNumber: 1,
            amount: 16666600,
            paidAmount: 5000000,
            dueDate: pastDue,
            chequeSayadiId: '1234567890123456',
          ),
          InstallmentEntity(
            id: 102,
            planId: 1,
            installmentNumber: 2,
            amount: 16666600,
            paidAmount: 6000000,
            dueDate: todayDue,
          ),
          InstallmentEntity(
            id: 103,
            planId: 1,
            installmentNumber: 3,
            amount: 16666600,
            paidAmount: 16666600,
            dueDate: futureDue,
          ),
        ],
        receiptCount: 1,
      ),
    ];
  }

  @override
  Future<Result<List<InstallmentPlanSummaryEntity>>>
      getAllPlanSummaries() async {
    return Success(returnEmpty ? [] : _buildSummaries());
  }

  @override
  Future<Result<InstallmentPlanSummaryEntity>> getPlanDetail(int planId) async {
    return Success(_buildSummaries().first);
  }

  @override
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByPlan(
    int planId,
  ) async {
    final paidEpoch =
        JalaliDateUtils.epochFromJalali(JalaliDateUtils.todayJalali());
    return Success([
      InstallmentPaymentEntity(
        id: 1,
        installmentId: 101,
        amount: 5000000,
        paidDate: paidEpoch,
        trackingCode: 'TR-998877',
        note: 'پرداخت قسط اول از حساب ملت',
        createdAt: 1700000000000,
      ),
    ]);
  }

  @override
  Future<Result<int>> createPlan(CreateInstallmentPlanParams params) async =>
      const Success(1);

  @override
  Future<Result<List<String>>> deletePlan(int planId) async =>
      const Success([]);

  @override
  Future<Result<void>> earlySettlePlan(EarlySettlePlanParams params) async =>
      const Success(null);

  @override
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByInstallment(
    int installmentId,
  ) async =>
      const Success([]);

  @override
  Future<Result<int>> payInstallment(PayInstallmentParams params) async =>
      const Success(1);

  @override
  Future<Result<String?>> rollbackPayment(int paymentId) async =>
      const Success(null);

  @override
  Future<Result<void>> undoEarlySettlement(int planId) async =>
      const Success(null);

  @override
  Future<Result<void>> updateInstallmentAmount(
    UpdateInstallmentAmountParams params,
  ) async =>
      const Success(null);

  @override
  Future<Result<void>> updatePlan(InstallmentPlanEntity plan) async =>
      const Success(null);

  @override
  Future<Result<void>> updatePlanMetadata(
    UpdateInstallmentPlanParams params,
  ) async =>
      const Success(null);

  @override
  Future<Result<void>> batchUpdateSayadiIds(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  ) async =>
      const Success(null);

  @override
  Future<Result<void>> setPlanCancelled(int planId, bool cancelled) async =>
      const Success(null);

  @override
  Future<Result<List<PlanAttachmentEntity>>> getPlanAttachments(int planId) async =>
      Success([
        PlanAttachmentEntity(
          id: 1,
          planId: planId,
          kind: PlanAttachmentKind.warranty,
          title: 'کپی قرارداد وام مسکن',
          filePath: '/tmp/nonexistent_warranty.webp',
          createdAt: 1700000000000,
        ),
      ]);

  @override
  Future<Result<int>> addPlanAttachment({
    required int planId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) async =>
      const Success(2);

  @override
  Future<Result<void>> deletePlanAttachment(int attachmentId) async =>
      const Success(null);
}

class _NoopChequeReminderScheduler implements ChequeReminderScheduler {
  @override
  Future<void> syncChequeReminders(List<ChequeEntity> cheques) async {}
}

class _FakeChequeRepo implements ChequeRepository {
  List<ChequeEntity> _buildCheques() {
    final today = JalaliDateUtils.todayJalali();
    return [
      ChequeEntity(
        id: 1,
        type: ChequeType.issued,
        sayadiId: '1234567890123456',
        amount: 25000000,
        dueDate: JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 2)),
        bankName: 'بانک ملت',
        accountId: 1,
        personId: 1,
        installmentId: 101,
        status: ChequeStatus.pending,
        isSayadRegistered: true,
        note: 'چک قسط اول وام مسکن',
      ),
      ChequeEntity(
        id: 2,
        type: ChequeType.issued,
        sayadiId: '9876543210987654',
        amount: 12000000,
        dueDate: JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, -3)),
        bankName: 'بانک ملی',
        accountId: 1,
        status: ChequeStatus.bounced,
        isSayadRegistered: false,
        note: 'چک خرید تجهیزات دفتر',
      ),
      ChequeEntity(
        id: 3,
        type: ChequeType.received,
        sayadiId: '5555666677778888',
        amount: 18000000,
        dueDate: JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 5)),
        bankName: 'بانک سامان',
        personId: 1,
        status: ChequeStatus.pending,
        isSayadRegistered: true,
      ),
    ];
  }

  @override
  Future<Result<List<ChequeEntity>>> getAllCheques() async =>
      Success(_buildCheques());

  @override
  Future<Result<List<ChequeEntity>>> getChequesByInstallment(int installmentId) async =>
      Success(_buildCheques().where((c) => c.installmentId == installmentId).toList());

  @override
  Future<Result<List<ChequeEntity>>> getChequesByBillOccurrence(int billOccurrenceId) async =>
      const Success([]);

  @override
  Future<Result<int>> createCheque(CreateChequeParams params) async => const Success(4);

  @override
  Future<Result<void>> updateCheque(UpdateChequeParams params) async => const Success(null);

  @override
  Future<Result<void>> passCheque(PassChequeParams params) async => const Success(null);

  @override
  Future<Result<void>> bounceCheque(int chequeId, {String? note}) async => const Success(null);

  @override
  Future<Result<void>> returnCheque(int chequeId, {String? note}) async => const Success(null);

  @override
  Future<Result<void>> revertToPending(int chequeId) async => const Success(null);

  @override
  Future<Result<void>> deleteCheque(int chequeId) async => const Success(null);
}

ChequesController _createFakeChequesController(
  _FakeChequeRepo chequeRepo,
  _FakeAccountRepo accountRepo,
  _FakePersonRepo personRepo, {
  PrivacyService? privacyService,
}) {
  return ChequesController(
    getAllChequesUseCase: GetAllChequesUseCase(chequeRepo),
    createChequeUseCase: CreateChequeUseCase(chequeRepo),
    updateChequeUseCase: UpdateChequeUseCase(chequeRepo),
    passChequeUseCase: PassChequeUseCase(chequeRepo),
    bounceChequeUseCase: BounceChequeUseCase(chequeRepo),
    returnChequeUseCase: ReturnChequeUseCase(chequeRepo),
    revertToPendingUseCase: RevertChequeToPendingUseCase(chequeRepo),
    deleteChequeUseCase: DeleteChequeUseCase(chequeRepo),
    syncRemindersUseCase: SyncChequeRemindersUseCase(
      chequeRepo,
      _NoopChequeReminderScheduler(),
    ),
    getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
    getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
    imageStorageService: Get.find<ImageStorageService>(),
    privacyService: privacyService,
  );
}

class _FakeDashboardRepo implements DashboardRepository {
  @override
  Future<Result<DashboardSummaryEntity>> getSummary() async {
    final today = JalaliDateUtils.todayJalali();
    return Success(
      DashboardSummaryEntity(
        totalBalance: 250000000,
        safeToSpend: 173000000,
        overdueCount: 2,
        overdueAmount: 33333200,
        overdueBillsCount: 1,
        overdueBillsAmount: 18500000,
        overdueChequesCount: 1,
        overdueChequesAmount: 12000000,
        monthlyObligations: 77000000,
        monthlyPaidAmount: 28000000,
        monthlyInstallmentsCommitment: 45000000,
        monthlyBillsCommitment: 20000000,
        monthlyChequesCommitment: 12000000,
        next7DaysCommitmentsAmount: 35946600,
        next7DaysCommitmentsCount: 3,
        activeAccountsCount: 3,
        totalAccountsCount: 4,
        activePlansCount: 3,
        totalRemainingInstallmentsDebt: 480000000,
        totalRemainingInstallmentsCount: 18,
        pendingIssuedChequesCount: 2,
        pendingIssuedChequesAmount: 37000000,
        pendingReceivedChequesCount: 1,
        pendingReceivedChequesAmount: 15000000,
        bouncedChequesCount: 1,
        totalReceivableFromPersons: 12500000,
        totalDebtToPersons: 3000000,
        categoryDebtBreakdown: const [
          CategoryDebtSummaryEntity(
            category: InstallmentCategory.bankLoan,
            remainingAmount: 320000000,
            activePlanCount: 1,
          ),
          CategoryDebtSummaryEntity(
            category: InstallmentCategory.personalInstallment,
            remainingAmount: 100000000,
            activePlanCount: 1,
          ),
          CategoryDebtSummaryEntity(
            category: InstallmentCategory.storeBnpl,
            remainingAmount: 60000000,
            activePlanCount: 1,
          ),
        ],
        overdueInstallments: [
          UpcomingInstallmentPreviewEntity(
            planId: 1,
            planTitle: 'وام مسکن و تعمیرات',
            providerName: 'بانک مسکن',
            installmentNumber: 3,
            remainingAmount: 16666600,
            dueDateEpoch:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, -6)),
            category: InstallmentCategory.bankLoan,
            paymentMethod: InstallmentPaymentMethod.autoDebit,
            isOverdue: true,
            isDueToday: false,
            daysOffsetFromToday: -6,
          ),
        ],
        upcomingInstallments: [
          UpcomingInstallmentPreviewEntity(
            planId: 1,
            planTitle: 'وام مسکن و تعمیرات',
            providerName: 'بانک مسکن',
            installmentNumber: 4,
            remainingAmount: 16666600,
            dueDateEpoch:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 3)),
            category: InstallmentCategory.bankLoan,
            paymentMethod: InstallmentPaymentMethod.autoDebit,
            isOverdue: false,
            isDueToday: false,
            daysOffsetFromToday: 3,
          ),
        ],
        upcomingBills: [
          UpcomingBillPreviewEntity(
            billId: 1,
            occurrenceId: 11,
            billTitle: 'اجاره آپارتمان و پارکینگ',
            periodKey: JalaliDateUtils.periodKeyFromJalali(today),
            expectedAmount: 18500000,
            dueDateEpoch:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, -2)),
            billKind: RecurringBillKind.housing,
            paymentMethod: BillPaymentMethod.manual,
            isVariableAmount: false,
            isOverdue: true,
            isDueToday: false,
            daysOffsetFromToday: -2,
          ),
          UpcomingBillPreviewEntity(
            billId: 2,
            occurrenceId: 21,
            billTitle: 'قبض برق مصرفی منزل',
            periodKey: JalaliDateUtils.periodKeyFromJalali(today),
            expectedAmount: 780000,
            dueDateEpoch: JalaliDateUtils.epochFromJalali(today),
            billKind: RecurringBillKind.utility,
            paymentMethod: BillPaymentMethod.autoDebit,
            isVariableAmount: true,
            isOverdue: false,
            isDueToday: true,
            daysOffsetFromToday: 0,
          ),
        ],
        upcomingCheques: [
          UpcomingChequePreviewEntity(
            chequeId: 2,
            type: ChequeType.issued,
            bankName: 'بانک ملی',
            sayadiId: '9876543210987654',
            amount: 12000000,
            dueDateEpoch:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, -3)),
            isSayadRegistered: false,
            isBounced: true,
            isOverdue: true,
            isDueToday: false,
            daysOffsetFromToday: -3,
          ),
          UpcomingChequePreviewEntity(
            chequeId: 3,
            type: ChequeType.received,
            bankName: 'بانک سامان',
            sayadiId: '1111222233334444',
            amount: 15000000,
            dueDateEpoch:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 5)),
            isSayadRegistered: true,
            isBounced: false,
            isOverdue: false,
            isDueToday: false,
            daysOffsetFromToday: 5,
          ),
        ],
        chequeCoverageWarnings: [
          ChequeCoverageEntity(
            accountId: 1,
            accountName: 'بانک ملت - حساب جاری حقوقی',
            accountBalance: 15000000,
            windowDays: 7,
            totalDueAmount: 25000000,
            chequeCount: 1,
            deficitAmount: 10000000,
            earliestDueDateEpoch:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 2)),
          ),
        ],
      ),
    );
  }
}

class _FakeAccountRepo implements AccountRepository {
  final List<AccountEntity> _items = [
    const AccountEntity(
      id: 1,
      name: 'بانک ملت - حساب جاری حقوقی',
      cardNumber: '6104337712345678',
      initialBalance: 150000000,
      currentBalance: 150000000,
    ),
  ];

  @override
  Future<Result<int>> createAccount(AccountEntity account) async =>
      const Success(2);

  @override
  Future<Result<List<AccountEntity>>> getActiveAccounts() async =>
      Success(List<AccountEntity>.from(_items));

  @override
  Future<Result<List<AccountEntity>>> getAllAccounts() async =>
      Success(List<AccountEntity>.from(_items));

  @override
  Future<Result<AccountEntity?>> getAccountById(int id) async =>
      Success(_items.cast<AccountEntity?>().firstWhere(
            (e) => e?.id == id,
            orElse: () => null,
          ));

  @override
  Future<Result<void>> updateAccount(AccountEntity account) async {
    final idx = _items.indexWhere((e) => e.id == account.id);
    if (idx >= 0) _items[idx] = account;
    return const Success(null);
  }

  @override
  Future<Result<void>> updateAccountsOrder(List<int> orderedAccountIds) async {
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount(int accountId) async {
    _items.removeWhere((e) => e.id == accountId);
    return const Success(null);
  }

  @override
  Future<Result<BulkDeleteAccountsResult>> deleteAccounts(
    List<int> accountIds,
  ) async {
    final before = _items.length;
    _items.removeWhere((e) => e.id != null && accountIds.contains(e.id));
    final deleted = before - _items.length;
    return Success(
      BulkDeleteAccountsResult(
        deletedCount: deleted,
        skippedWithTransactionsCount: accountIds.length - deleted,
      ),
    );
  }

  @override
  Future<Result<AccountMonthlyReportEntity>> getAccountMonthlyReport(
    int accountId, {
    int days = 30,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Success(
      AccountMonthlyReportEntity(
        account: _items.first,
        totalDepositsToman: 4500000,
        totalWithdrawalsToman: 1200000,
        depositCount: 1,
        withdrawalCount: 1,
        hasSmsPermission: true,
        transactions: [
          AccountTransactionActivityEntity(
            id: 'sms_1',
            direction: AccountTransactionDirection.deposit,
            amountToman: 4500000,
            balanceAfterToman: 150000000,
            title: 'واریز حقوق',
            occurredAtEpoch: now - 3600000,
            source: AccountActivitySource.sms,
          ),
          AccountTransactionActivityEntity(
            id: 'tx_1',
            direction: AccountTransactionDirection.withdrawal,
            amountToman: 1200000,
            title: 'خرید روزانه',
            note: 'سوپرمارکت',
            occurredAtEpoch: now - 86400000,
            source: AccountActivitySource.localTransaction,
          ),
        ],
      ),
    );
  }
}

class _NoopPersonReminderScheduler implements PersonReminderScheduler {
  @override
  Future<void> syncPersonReminders(
    List<PersonEntryEntity> openEntriesWithDueDate,
    Map<int, String> personNamesById,
  ) async {}
}

class _FakePersonRepo implements PersonRepository {
  @override
  Future<Result<List<PersonEntity>>> getAllPersons() async {
    return const Success([
      PersonEntity(
        id: 1,
        name: 'محمدرضا حسینی طباطبایی',
        phone: '09123456789',
        cardNumber: '6037991122334455',
        groupTag: 'FRIEND',
        includeInNetWorth: true,
        netBalance: 12500000,
        openEntriesCount: 2,
        createdAt: 1700000000000,
      ),
      PersonEntity(
        id: 2,
        name: 'فروشگاه لوازم خانگی البرز',
        phone: '02188776655',
        groupTag: 'SHOP',
        includeInNetWorth: true,
        netBalance: -4200000,
        openEntriesCount: 1,
        createdAt: 1700000001000,
      ),
    ]);
  }

  @override
  Future<Result<PersonDetailEntity>> getPersonDetail(int personId) async {
    final today = JalaliDateUtils.todayJalali();
    final todayEpoch = JalaliDateUtils.epochFromJalali(today);
    final dueEpoch = JalaliDateUtils.epochFromJalali(
      JalaliDateUtils.addDays(today, 3),
    );
    final pastEpoch = JalaliDateUtils.epochFromJalali(
      JalaliDateUtils.addDays(today, -30),
    );

    return Success(
      PersonDetailEntity(
        person: const PersonEntity(
          id: 1,
          name: 'محمدرضا حسینی طباطبایی',
          phone: '09123456789',
          cardNumber: '6037991122334455',
          iban: 'IR120170000000123456789012',
          groupTag: 'FRIEND',
          includeInNetWorth: true,
          netBalance: 12500000,
          openEntriesCount: 2,
          createdAt: 1700000000000,
        ),
        openEntries: [
          PersonEntryEntity(
            id: 101,
            personId: 1,
            type: PersonEntryType.creditIncrease,
            amount: 15000000,
            title: 'پرداخت سهم خرید گروهی سفر شمال و اجاره ویلا',
            note: 'با ریز اقلام برای تسویه آخر ماه',
            entryDate: todayEpoch,
            dueDate: dueEpoch,
            trackingCode: '99887766',
            linkedAccountTxId: 50,
            linkedAccountId: 1,
            items: const [
              PersonEntryItemEntity(
                id: 1,
                entryId: 101,
                itemTitle: 'سهم اجاره ویلا دو شب',
                itemAmount: 10000000,
              ),
              PersonEntryItemEntity(
                id: 2,
                entryId: 101,
                itemTitle: 'سهم خرید مواد غذایی و بنزین',
                itemAmount: 5000000,
              ),
            ],
          ),
          PersonEntryEntity(
            id: 102,
            personId: 1,
            type: PersonEntryType.paymentReceived,
            amount: 2500000,
            title: 'علی‌الحساب واریزی کارت به کارت',
            entryDate: todayEpoch,
          ),
        ],
        closedPeriods: [
          SettlementCheckpointEntity(
            id: 10,
            personId: 1,
            settledAt: pastEpoch,
            note: 'تسویه کامل حساب تابستان',
            entries: [
              PersonEntryEntity(
                id: 90,
                personId: 1,
                type: PersonEntryType.creditIncrease,
                amount: 3000000,
                title: 'قرض کوتاه‌مدت',
                entryDate: pastEpoch,
                settlementId: 10,
              ),
              PersonEntryEntity(
                id: 91,
                personId: 1,
                type: PersonEntryType.paymentReceived,
                amount: 3000000,
                title: 'بازپرداخت کامل قرض',
                entryDate: pastEpoch,
                settlementId: 10,
              ),
            ],
          ),
        ],
        linkedPlans: const [
          PersonLinkedInstallmentPlanEntity(
            planId: 1,
            title: 'صندوق وام خانگی خانواده',
            providerName: 'محمدرضا حسینی طباطبایی',
            category: InstallmentCategory.personalInstallment,
            remainingAmount: 12000000,
            unpaidCount: 4,
            totalCount: 10,
            isCompleted: false,
            isCancelled: false,
          ),
        ],
        linkedBills: const [
          PersonLinkedRecurringBillEntity(
            billId: 1,
            title: 'اجاره پارکینگ مشترک',
            billKind: RecurringBillKind.housing,
            billingCycle: BillingCycle.monthly,
            defaultAmount: 2500000,
            isActive: true,
            pendingCount: 1,
            paidCount: 3,
          ),
        ],
        linkedCheques: [
          PersonLinkedChequeEntity(
            chequeId: 1,
            type: ChequeType.received,
            bankName: 'بانک سامان',
            amount: 12500000,
            dueDate: dueEpoch,
            status: ChequeStatus.pending,
            sayadiId: '1234567890123456',
          ),
        ],
      ),
    );
  }

  @override
  Future<Result<int>> createPerson(CreatePersonParams params) async =>
      const Success(3);

  @override
  Future<Result<void>> updatePerson(UpdatePersonParams params) async =>
      const Success(null);

  @override
  Future<Result<void>> deletePerson(int personId) async =>
      const Success(null);

  @override
  Future<Result<int>> createPersonEntry(CreatePersonEntryParams params) async =>
      const Success(103);

  @override
  Future<Result<void>> updatePersonEntry(UpdatePersonEntryParams params) async =>
      const Success(null);

  @override
  Future<Result<void>> deletePersonEntry(int entryId) async =>
      const Success(null);

  @override
  Future<Result<int>> closeSettlementPeriod({
    required int personId,
    String? note,
  }) async =>
      const Success(11);

  @override
  Future<Result<void>> reopenSettlementPeriod({
    required int personId,
    required int checkpointId,
  }) async =>
      const Success(null);

  @override
  Future<Result<List<PersonEntryEntity>>> getOpenEntriesWithDueDate() async =>
      const Success([]);
}

Widget _wrapTestApp(Widget home, {bool dark = false}) {
  UiTheme.setDarkMode(dark);
  return GetMaterialApp(
    locale: const Locale('fa', 'IR'),
    fallbackLocale: const Locale('fa', 'IR'),
    supportedLocales: const [Locale('fa', 'IR')],
    localizationsDelegates: const [
      PersianMaterialLocalizations.delegate,
      PersianCupertinoLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    theme: dark ? AppTheme.dark : AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppTheme.init(isDarkMode: false);
  });

  setUp(() {
    Get.testMode = true;
    Get.put<ThemeService>(ThemeService());
    Get.put<PrivacyService>(PrivacyService());
    Get.put<ImageStorageService>(ImageStorageService());
  });

  tearDown(() {
    Get.reset();
  });

  Future<void> setPhoneViewport(
    WidgetTester tester, {
    Size size = const Size(384, 856),
    double bottomInset = 0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = FakeViewPadding(bottom: bottomInset);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
  }

  testWidgets('DashboardScreen renders cleanly on 384x856', (tester) async {
    await setPhoneViewport(tester);
    Get.put(
      DashboardController(
        getDashboardSummaryUseCase:
            GetDashboardSummaryUseCase(_FakeDashboardRepo()),
        themeService: Get.find<ThemeService>(),
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const DashboardScreen()));
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('InstallmentsScreen renders cleanly with plans and empty+keyboard',
      (tester) async {
    await setPhoneViewport(tester);
    final repo = _FakeInstallmentRepo();
    final ctrl = Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const InstallmentsScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    // Trigger empty search result while keyboard is open
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    ctrl.setSearchQuery('چیزی که وجود ندارد');
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('AddInstallmentPlanScreen renders cleanly with values and keyboard',
      (tester) async {
    await setPhoneViewport(tester);
    final repo = _FakeInstallmentRepo();
    final ctrl = Get.put(
      AddInstallmentPlanController(
        createPlanUseCase: CreateInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );
    ctrl.installmentAmountController.text = '16,666,600';
    ctrl.onInstallmentAmountChanged('16,666,600');
    ctrl.setIntervalType(InstallmentIntervalType.custom);
    ctrl.addGuarantee(
      const PlanGuaranteeEntity(
        guaranteeType: GuaranteeType.guarantor,
        name: 'علی رضایی',
      ),
    );

    await tester.pumpWidget(_wrapTestApp(const AddInstallmentPlanScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    // Scroll through entire ListView to verify every child lays out cleanly
    final scrollable = find.byType(Scrollable).first;
    await tester.fling(scrollable, const Offset(0, -400), 1000);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.fling(scrollable, const Offset(0, -400), 1000);
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('PlanDetailScreen & all bottom sheets render cleanly on 384x856',
      (tester) async {
    await setPhoneViewport(tester);
    final repo = _FakeInstallmentRepo();
    Get.put(
      PlanDetailController(
        getPlanDetailUseCase: GetInstallmentPlanDetailUseCase(repo),
        getInstallmentPaymentsUseCase: GetInstallmentPaymentsUseCase(repo),
        payInstallmentUseCase: PayInstallmentUseCase(repo),
        rollbackPaymentUseCase: RollbackInstallmentPaymentUseCase(repo),
        updateInstallmentAmountUseCase: UpdateInstallmentAmountUseCase(repo),
        earlySettlePlanUseCase: EarlySettlePlanUseCase(repo),
        undoEarlySettlementUseCase: UndoEarlySettlementUseCase(repo),
        deletePlanUseCase: DeleteInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(_FakeAccountRepo()),
        imageStorageService: Get.find<ImageStorageService>(),
        initialPlanId: 1,
      ),
    );

    await tester.pumpWidget(_wrapTestApp(const PlanDetailScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('جدول اقساط'), findsOneWidget);

    final summary =
        (await repo.getPlanDetail(1) as Success<InstallmentPlanSummaryEntity>)
            .data;
    final ctx = tester.element(find.byType(PlanDetailScreen));

    // 1) Payment sheet
    showInstallmentPaymentSheet(
      context: ctx,
      installment: summary.installments.first,
      existingPayments: [
        InstallmentPaymentEntity(
          id: 1,
          installmentId: 101,
          amount: 5000000,
          paidDate: summary.installments.first.dueDate,
          trackingCode: 'TR-1',
          createdAt: 1700000000000,
        ),
      ],
      activeAccounts: (await _FakeAccountRepo().getActiveAccounts()
              as Success<List<AccountEntity>>)
          .data,
      imageStorageService: Get.find<ImageStorageService>(),
    );
    await tester.pump(const Duration(milliseconds: 300));
    Navigator.of(ctx, rootNavigator: true).pop();
    await tester.pump(const Duration(milliseconds: 300));

    // 2) Early settlement sheet
    showEarlySettlementSheet(
      context: ctx,
      totalRemaining: 120000000,
      activeAccounts: (await _FakeAccountRepo().getActiveAccounts()
              as Success<List<AccountEntity>>)
          .data,
    );
    await tester.pump(const Duration(milliseconds: 300));
    Navigator.of(ctx, rootNavigator: true).pop();
    await tester.pump(const Duration(milliseconds: 300));

    // 3) Edit installment sheet
    showEditInstallmentSheet(
      context: ctx,
      installment: summary.installments.first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    Navigator.of(ctx, rootNavigator: true).pop();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('AccountsScreen and PersonsScreen render cleanly on 384x856',
      (tester) async {
    await setPhoneViewport(tester);
    Get.put(
      AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(_FakeAccountRepo()),
        createAccountUseCase: CreateAccountUseCase(_FakeAccountRepo()),
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const AccountsScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    // Open Add Account Chooser BottomSheet -> select Manual -> open Form Sheet with keyboard
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('افزودن دستی'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pump(const Duration(milliseconds: 100));
    Navigator.of(tester.element(find.byType(AccountsScreen)), rootNavigator: true)
        .pop();
    await tester.pump(const Duration(milliseconds: 300));
    tester.view.viewInsets = FakeViewPadding.zero;

    // 5) AccountsScreen & AccountDetailScreen render cleanly
    final accountRepo2 = _FakeAccountRepo();
    Get.put(
      AccountDetailController(
        getMonthlyReportUseCase: GetAccountMonthlyReportUseCase(accountRepo2),
        updateAccountUseCase: UpdateAccountUseCase(accountRepo2),
        deleteAccountUseCase: DeleteAccountUseCase(accountRepo2),
        initialAccountId: 1,
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const AccountDetailScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    Get.put(
      PersonsController(
        getAllPersonsUseCase: GetAllPersonsUseCase(_FakePersonRepo()),
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const PersonsScreen()));
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('All screens survive narrow 320x640 viewport + 1.2x text scale',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = _FakeInstallmentRepo();
    Get.put(
      DashboardController(
        getDashboardSummaryUseCase:
            GetDashboardSummaryUseCase(_FakeDashboardRepo()),
        themeService: Get.find<ThemeService>(),
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const DashboardScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const InstallmentsScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    final addCtrl = Get.put(
      AddInstallmentPlanController(
        createPlanUseCase: CreateInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );
    addCtrl.installmentAmountController.text = '16,666,600';
    addCtrl.onInstallmentAmountChanged('16,666,600');
    await tester.pumpWidget(_wrapTestApp(const AddInstallmentPlanScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    Get.put(
      PlanDetailController(
        getPlanDetailUseCase: GetInstallmentPlanDetailUseCase(repo),
        getInstallmentPaymentsUseCase: GetInstallmentPaymentsUseCase(repo),
        payInstallmentUseCase: PayInstallmentUseCase(repo),
        rollbackPaymentUseCase: RollbackInstallmentPaymentUseCase(repo),
        updateInstallmentAmountUseCase: UpdateInstallmentAmountUseCase(repo),
        earlySettlePlanUseCase: EarlySettlePlanUseCase(repo),
        undoEarlySettlementUseCase: UndoEarlySettlementUseCase(repo),
        deletePlanUseCase: DeleteInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(_FakeAccountRepo()),
        imageStorageService: Get.find<ImageStorageService>(),
        initialPlanId: 1,
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const PlanDetailScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(
      find.text('وام مسکن و تعمیرات منزل بسیار طولانی برای تست سرریز'),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('جدول اقساط'), findsOneWidget);

    // Open more menu -> tap delete option to verify confirmation dialog renders cleanly
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.deletePlanTitle));
    await tester.pump(const Duration(milliseconds: 300));
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets(
      'Popping AddInstallmentPlanScreen (via AppPages) and all 4 bottom sheets never uses disposed TextEditingController',
      (tester) async {
    await setPhoneViewport(tester);
    Get.testMode = false;
    final repo = _FakeInstallmentRepo();
    final accountRepo = _FakeAccountRepo();
    final dashboardRepo = _FakeDashboardRepo();

    Get.put<InstallmentRepository>(repo);
    Get.put<ReminderScheduler>(_NoopReminderScheduler());
    Get.put<ChequeRepository>(_FakeChequeRepo());
    Get.put<ChequeReminderScheduler>(_NoopChequeReminderScheduler());
    Get.put<AccountRepository>(accountRepo);
    Get.put<PersonRepository>(_FakePersonRepo());
    Get.put<DashboardRepository>(dashboardRepo);
    Get.put(
      DashboardController(
        getDashboardSummaryUseCase: GetDashboardSummaryUseCase(dashboardRepo),
        themeService: Get.find<ThemeService>(),
      ),
    );
    Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        locale: const Locale('fa', 'IR'),
        fallbackLocale: const Locale('fa', 'IR'),
        supportedLocales: const [Locale('fa', 'IR')],
        localizationsDelegates: const [
          PersianMaterialLocalizations.delegate,
          PersianCupertinoLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        theme: AppTheme.light,
        getPages: AppPages.routes,
        home: const InstallmentsScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // 1) Push AddInstallmentPlanScreen via named route, focus/type in TextFormField, then pop while keyboard closes
    Get.toNamed(AppRoutes.addInstallmentPlan);
    await tester.pumpAndSettle();

    final firstPlanField = find.byType(TextFormField).first;
    await tester.tap(firstPlanField);
    await tester.enterText(firstPlanField, 'وام خودرو');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    Get.back(result: true);
    for (var i = 0; i < 12; i++) {
      tester.view.viewInsets =
          FakeViewPadding(bottom: (300 - i * 25).clamp(0, 300).toDouble());
      await tester.pump(const Duration(milliseconds: 40));
    }
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    // Helper to step bottom-sheet dismissal frames while keyboard closes
    Future<void> dismissSheetWithKeyboard(BuildContext ctx) async {
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      Navigator.of(ctx, rootNavigator: true).pop();
      for (var i = 0; i < 10; i++) {
        tester.view.viewInsets = FakeViewPadding(bottom: (300 - i * 30).toDouble());
        await tester.pump(const Duration(milliseconds: 40));
      }
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
    }

    final summary =
        (await repo.getPlanDetail(1) as Success<InstallmentPlanSummaryEntity>)
            .data;
    final activeAccounts =
        (await accountRepo.getActiveAccounts() as Success<List<AccountEntity>>)
            .data;
    final ctx = tester.element(find.byType(InstallmentsScreen));

    // 2) InstallmentPaymentSheet
    showInstallmentPaymentSheet(
      context: ctx,
      installment: summary.installments.first,
      existingPayments: const [],
      activeAccounts: activeAccounts,
      imageStorageService: Get.find<ImageStorageService>(),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'یادداشت تست');
    await dismissSheetWithKeyboard(ctx);

    // 3) EarlySettlementSheet
    showEarlySettlementSheet(
      context: ctx,
      totalRemaining: 120000000,
      activeAccounts: activeAccounts,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'تسویه زودهنگام');
    await dismissSheetWithKeyboard(ctx);

    // 4) EditInstallmentSheet
    showEditInstallmentSheet(
      context: ctx,
      installment: summary.installments.first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'ویرایش مبلغ');
    await dismissSheetWithKeyboard(ctx);

    // 5) AccountsScreen CreateAccountSheet (open chooser, pick manual, type, tap Save, animate keyboard close)
    Get.put(
      AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(accountRepo),
        createAccountUseCase: CreateAccountUseCase(accountRepo),
      ),
    );
    Get.to(() => const AccountsScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('افزودن دستی'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'حساب تست');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pump();
    await tester.tap(find.text('ذخیره'));
    for (var i = 0; i < 10; i++) {
      tester.view.viewInsets =
          FakeViewPadding(bottom: (260 - i * 26).clamp(0, 260).toDouble());
      await tester.pump(const Duration(milliseconds: 40));
    }
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
  });

  testWidgets(
      'Toggling Light/Dark theme across pushed routes never throws InheritedElement assertion',
      (tester) async {
    await setPhoneViewport(tester);
    Get.testMode = false;

    final repo = _FakeInstallmentRepo();
    final accountRepo = _FakeAccountRepo();
    final dashboardRepo = _FakeDashboardRepo();
    final themeService = Get.find<ThemeService>();

    final billRepo = _FakeRecurringBillRepo();
    final chequeRepo = _FakeChequeRepo();
    final personRepo = _FakePersonRepo();
    Get.put<InstallmentRepository>(repo);
    Get.put<ReminderScheduler>(_NoopReminderScheduler());
    Get.put<RecurringBillRepository>(billRepo);
    Get.put<BillReminderScheduler>(_NoopBillReminderScheduler());
    Get.put<ChequeRepository>(chequeRepo);
    Get.put<ChequeReminderScheduler>(_NoopChequeReminderScheduler());
    Get.put<AccountRepository>(accountRepo);
    Get.put<PersonRepository>(personRepo);
    Get.put<DashboardRepository>(dashboardRepo);
    Get.put(
      DashboardController(
        getDashboardSummaryUseCase: GetDashboardSummaryUseCase(dashboardRepo),
        themeService: themeService,
        privacyService: Get.find<PrivacyService>(),
      ),
    );
    Get.put(
      AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(accountRepo),
        createAccountUseCase: CreateAccountUseCase(accountRepo),
        privacyService: Get.find<PrivacyService>(),
      ),
    );
    Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        privacyService: Get.find<PrivacyService>(),
      ),
    );
    Get.put(
      _createFakeBillsController(
        billRepo,
        accountRepo,
        privacyService: Get.find<PrivacyService>(),
      ),
    );
    Get.put(
      _createFakeChequesController(
        chequeRepo,
        accountRepo,
        personRepo,
        privacyService: Get.find<PrivacyService>(),
      ),
    );
    Get.put(
      PersonsController(
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
        privacyService: Get.find<PrivacyService>(),
      ),
    );
    Get.put(MainNavigationController());

    await tester.pumpWidget(
      Obx(() {
        final isDark = themeService.isDarkMode.value;
        return GetMaterialApp(
          locale: const Locale('fa', 'IR'),
          fallbackLocale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('fa', 'IR')],
          localizationsDelegates: const [
            PersianMaterialLocalizations.delegate,
            PersianCupertinoLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          theme: isDark ? AppTheme.dark : AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          initialRoute: AppRoutes.dashboard,
          getPages: AppPages.routes,
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      }),
    );
    await tester.pumpAndSettle();

    // Tap dark-mode toggle on DashboardScreen
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(themeService.isDarkMode.value, isTrue);

    // Navigate to InstallmentsScreen and toggle theme + brightness change
    Get.toNamed(AppRoutes.installments);
    await tester.pumpAndSettle();

    themeService.toggleTheme();
    await tester.pumpAndSettle();
    expect(themeService.isDarkMode.value, isFalse);

    themeService.setThemeMode(ThemeMode.system);
    themeService.didChangePlatformBrightness();
    await tester.pumpAndSettle();

    // Toggle back on DashboardScreen
    Get.back();
    await tester.pumpAndSettle();
    themeService.toggleTheme();
    await tester.pumpAndSettle();
  });

  testWidgets(
      'MainNavigationScreen BottomNav switches all 4 tabs, toggles privacy mode, and survives 320x640 + 1.2x scale',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = _FakeInstallmentRepo();
    final billRepo = _FakeRecurringBillRepo();
    final accountRepo = _FakeAccountRepo();
    final dashboardRepo = _FakeDashboardRepo();
    final privacyService = Get.find<PrivacyService>();

    Get.put(
      DashboardController(
        getDashboardSummaryUseCase: GetDashboardSummaryUseCase(dashboardRepo),
        themeService: Get.find<ThemeService>(),
        privacyService: privacyService,
      ),
    );
    Get.put(
      AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(accountRepo),
        createAccountUseCase: CreateAccountUseCase(accountRepo),
        privacyService: privacyService,
      ),
    );
    Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        privacyService: privacyService,
      ),
    );
    Get.put(
      _createFakeBillsController(
        billRepo,
        accountRepo,
        privacyService: privacyService,
      ),
    );
    Get.put(
      PersonsController(
        getAllPersonsUseCase: GetAllPersonsUseCase(_FakePersonRepo()),
        privacyService: privacyService,
      ),
    );
    final navCtrl = Get.put(MainNavigationController());

    await tester.pumpWidget(_wrapTestApp(const MainNavigationScreen()));
    await tester.pumpAndSettle();

    // Dashboard tab shows Safe-to-Spend & Quick Actions
    expect(navCtrl.currentIndex.value, 0);
    expect(find.text('مبلغ آزاد قابل خرج'), findsOneWidget);

    // Toggle privacy mode on Dashboard
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(privacyService.isPrivacyMode.value, isTrue);
    expect(find.text('•••••• تومان'), findsWidgets);

    // Switch through Accounts, Installments, Persons tabs via BottomNav labels
    await tester.tap(find.text('حساب‌ها').last);
    await tester.pumpAndSettle();
    expect(navCtrl.currentIndex.value, 1);

    await tester.tap(find.text('اقساط').first);
    await tester.pumpAndSettle();
    expect(navCtrl.currentIndex.value, 2);

    await tester.tap(find.text('اشخاص').last);
    await tester.pumpAndSettle();
    expect(navCtrl.currentIndex.value, 3);
  });

  testWidgets(
      'AddInstallmentPlanScreen supports 15 paid / 10 remaining and removes Rial-to-Toman button',
      (tester) async {
    await setPhoneViewport(tester);
    final repo = _FakeInstallmentRepo();
    final ctrl = Get.put(
      AddInstallmentPlanController(
        createPlanUseCase: CreateInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );

    ctrl.installmentAmountController.text = '5,000,000';
    ctrl.onInstallmentAmountChanged('5,000,000');
    ctrl.countController.text = '25';
    ctrl.onCountChanged('25');
    ctrl.paidCountController.text = '15';
    ctrl.onPaidCountChanged('15');

    await tester.pumpWidget(_wrapTestApp(const AddInstallmentPlanScreen()));
    await tester.pumpAndSettle();

    // Rial-to-Toman conversion button must not be shown
    expect(find.textContaining('ریال'), findsNothing);

    // Scroll down to verify live summary, date anchor chip, schedule preview, and paid summary
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('۱۵ قسط پرداخت‌شده • ۱۰ قسط باقی‌مانده'),
      300,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('۱۵ قسط پرداخت‌شده • ۱۰ قسط باقی‌مانده'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('سررسید قسط بعدی (قسط ۱۶)'),
      300,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('سررسید قسط بعدی (قسط ۱۶)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining('اقساط ۱ تا ۱۵ • پرداخت‌شده'),
      300,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('اقساط ۱ تا ۱۵ • پرداخت‌شده'), findsOneWidget);
    expect(find.textContaining('قسط ۱۶'), findsOneWidget);
  });

  testWidgets(
      'TargetedSmsAccountsSheet & AccountFormSheet render with zero overflow at 320x640 + 1.2x scale',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final accountRepo = _FakeAccountRepo();
    Get.put(
      AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(accountRepo),
        createAccountUseCase: CreateAccountUseCase(accountRepo),
      ),
    );

    await tester.pumpWidget(_wrapTestApp(const AccountsScreen()));
    await tester.pumpAndSettle();

    // Open chooser -> targeted SMS sheet (includes syncRegisteredOnly option when syncFromSms account exists)
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.addAccountTargeted));
    await tester.pumpAndSettle();

    // Add a 2nd draft card and verify no overflow even at 320x640 + 1.2x text scale
    await tester.ensureVisible(find.text(AppStrings.addAnotherAccountDraft));
    await tester.tap(find.text(AppStrings.addAnotherAccountDraft));
    await tester.pumpAndSettle();

    // Close sheet via close icon or back
    Navigator.of(
      tester.element(find.text(AppStrings.targetedAccountsSheetTitle)),
      rootNavigator: true,
    ).pop();
    await tester.pumpAndSettle();

    // Open manual AccountFormSheet and verify no overflow
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.addAccountManual));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.accountSyncFromSmsLabel), findsOneWidget);
  });

  testWidgets(
      'Phase 1: AddInstallmentPlanScreen (all 3 categories + SerialChequesSheet) & cheque PlanDetailScreen survive 320x640 + 1.2x scale',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = _FakeInstallmentRepo();
    final addCtrl = Get.put(
      AddInstallmentPlanController(
        createPlanUseCase: CreateInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );
    addCtrl.installmentAmountController.text = '3,000,000';
    addCtrl.onInstallmentAmountChanged('3,000,000');
    addCtrl.countController.text = '4';
    addCtrl.onCountChanged('4');

    await tester.pumpWidget(_wrapTestApp(const AddInstallmentPlanScreen()));
    await tester.pumpAndSettle();

    // Switch through all 3 categories
    addCtrl.setCategory(InstallmentCategory.personalInstallment);
    addCtrl.setSubType(InstallmentSubType.homeFund);
    await tester.pumpAndSettle();
    expect(find.text('صندوق وام خانگی'), findsWidgets);

    addCtrl.setCategory(InstallmentCategory.storeBnpl);
    addCtrl.setSubType(InstallmentSubType.storeCheque);
    addCtrl.setPaymentMethod(InstallmentPaymentMethod.cheque);
    await tester.pumpAndSettle();

    // Open SerialChequesSheet on 320x640 + 1.2x scale
    final ctx = tester.element(find.byType(AddInstallmentPlanScreen));
    showSerialChequesSheet(
      context: ctx,
      items: addCtrl.previewRows
          .map(
            (r) => SerialChequeEntryItem(
              keyId: r.installmentNumber,
              installmentNumber: r.installmentNumber,
              amount: r.amount,
              dueDateEpoch: r.dueDateEpoch,
              isSettled: r.isInitiallyPaid,
            ),
          )
          .toList(),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.serialChequesTitle), findsOneWidget);
    Navigator.of(ctx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    // Also render PlanDetailScreen with cheque plan, realFinancingCost, & guarantees
    Get.put(
      PlanDetailController(
        getPlanDetailUseCase: GetInstallmentPlanDetailUseCase(repo),
        getInstallmentPaymentsUseCase: GetInstallmentPaymentsUseCase(repo),
        payInstallmentUseCase: PayInstallmentUseCase(repo),
        rollbackPaymentUseCase: RollbackInstallmentPaymentUseCase(repo),
        updateInstallmentAmountUseCase: UpdateInstallmentAmountUseCase(repo),
        earlySettlePlanUseCase: EarlySettlePlanUseCase(repo),
        undoEarlySettlementUseCase: UndoEarlySettlementUseCase(repo),
        deletePlanUseCase: DeleteInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(_FakeAccountRepo()),
        imageStorageService: Get.find<ImageStorageService>(),
        initialPlanId: 1,
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const PlanDetailScreen()));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.edit_outlined), findsWidgets);
  });

  testWidgets(
      'Theme focus border contrasts with input fill and JalaliDatePickerFieldWidget selects date',
      (tester) async {
    await setPhoneViewport(tester);

    // Verify Light and Dark input-fill border tokens contrast with BgColor.second
    UiTheme.setDarkMode(false);
    expect(BorderColor.inputFill, isNot(equals(BgColor.second)));
    expect(BorderColor.inputFill, isNot(equals(BgColor.first)));

    UiTheme.setDarkMode(true);
    expect(BorderColor.inputFill, isNot(equals(BgColor.second)));
    expect(BorderColor.inputFill, isNot(equals(BgColor.first)));
    UiTheme.setDarkMode(false);

    Jalali? picked;
    final initial = Jalali(1405, 10, 7);
    await tester.pumpWidget(
      _wrapTestApp(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) {
                return JalaliDatePickerFieldWidget(
                  title: AppStrings.firstDueDateLabel,
                  selectedDate: picked ?? initial,
                  onChanged: (d) => setState(() => picked = d),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(JalaliDateUtils.formatJalali(initial)), findsOneWidget);

    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();

    // Pick day 15 in Persian calendar dialog (handles Persian or ASCII digits)
    final day15 = find.text('۱۵').evaluate().isNotEmpty
        ? find.text('۱۵').first
        : find.text('15').first;
    await tester.tap(day15);
    await tester.pumpAndSettle();
    final confirmBtn = find.text('تایید').evaluate().isNotEmpty
        ? find.text('تایید').first
        : find.text('تأیید').first;
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked!.day, 15);
    expect(find.text(JalaliDateUtils.formatJalali(picked!)), findsOneWidget);
  });

  testWidgets(
      'Phase 2: RecurringBills tab, AddRecurringBillScreen (Rial ÷10 + cycles + months), Detail, & sheets survive 320x640 + 1.2x scale (Light & Dark)',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = _FakeInstallmentRepo();
    final billRepo = _FakeRecurringBillRepo();
    final accountRepo = _FakeAccountRepo();
    final personRepo = _FakePersonRepo();
    final dashboardRepo = _FakeDashboardRepo();
    final privacyService = Get.find<PrivacyService>();

    Get.put(
      DashboardController(
        getDashboardSummaryUseCase: GetDashboardSummaryUseCase(dashboardRepo),
        themeService: Get.find<ThemeService>(),
        privacyService: privacyService,
      ),
    );
    Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        privacyService: privacyService,
      ),
    );
    Get.put(
      _createFakeBillsController(
        billRepo,
        accountRepo,
        privacyService: privacyService,
      ),
    );

    // 1) DashboardScreen with combined obligations & upcoming bills in Light and Dark
    for (final dark in [false, true]) {
      await tester.pumpWidget(_wrapTestApp(const DashboardScreen(), dark: dark));
      await tester.pumpAndSettle();
      expect(find.textContaining('قبض برق مصرفی منزل'), findsOneWidget);
    }

    // 2) InstallmentsScreen switched to Tab 2 (Recurring Bills) in Light and Dark
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(
          const InstallmentsScreen(initialSubTabIndex: 1),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.recurringBillsTabLabel), findsOneWidget);
      expect(find.textContaining('اجاره آپارتمان'), findsOneWidget);
    }

    // 3) AddRecurringBillScreen: switch kinds, test Rial ÷ 10 converter, variable toggle, cycles, active months
    final addCtrl = Get.put(
      AddRecurringBillController(
        createBillUseCase: CreateRecurringBillUseCase(billRepo),
        updateBillUseCase: UpdateRecurringBillUseCase(billRepo),
        getBillDetailUseCase: GetRecurringBillDetailUseCase(billRepo),
        syncRemindersUseCase: SyncBillRemindersUseCase(
          billRepo,
          _NoopBillReminderScheduler(),
        ),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
        getExpenseCategoriesUseCase: GetExpenseCategoriesUseCase(billRepo),
      ),
    );

    await tester.pumpWidget(_wrapTestApp(const AddRecurringBillScreen()));
    await tester.pumpAndSettle();

    addCtrl.selectKind(RecurringBillKind.housing);
    addCtrl.setBillingCycle(BillingCycle.semiannual);
    await tester.pumpAndSettle();

    final addScrollable = find.byType(Scrollable).first;
    final amountFinder = find.descendant(
      of: find.byType(AmountTextFieldWidget),
      matching: find.byType(TextFormField),
    );
    await tester.scrollUntilVisible(
      amountFinder,
      250,
      scrollable: addScrollable,
    );
    await tester.pumpAndSettle();
    await tester.enterText(amountFinder.first, '12,500,000');
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.rialToTomanButton).first);
    await tester.pumpAndSettle();
    expect(addCtrl.amountController.text, '1,250,000');

    // 4) RecurringBillDetailScreen + BillPaymentSheet + RenewBillSheet in Light & Dark
    final detailCtrl = Get.put(
      RecurringBillDetailController(
        getBillDetailUseCase: GetRecurringBillDetailUseCase(billRepo),
        payOccurrenceUseCase: PayBillOccurrenceUseCase(billRepo),
        rollbackUseCase: RollbackBillOccurrencePaymentUseCase(billRepo),
        skipUseCase: SkipBillOccurrenceUseCase(billRepo),
        unskipUseCase: UnskipBillOccurrenceUseCase(billRepo),
        updateAmountUseCase: UpdateBillOccurrenceAmountUseCase(billRepo),
        renewBillUseCase: RenewRecurringBillUseCase(billRepo),
        toggleActiveUseCase: ToggleRecurringBillActiveUseCase(billRepo),
        deleteBillUseCase: DeleteRecurringBillUseCase(billRepo),
        syncRemindersUseCase: SyncBillRemindersUseCase(
          billRepo,
          _NoopBillReminderScheduler(),
        ),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
        getExpenseCategoriesUseCase: GetExpenseCategoriesUseCase(billRepo),
        imageStorageService: Get.find<ImageStorageService>(),
        privacyService: privacyService,
      ),
    );
    await detailCtrl.loadDetail(overrideBillId: 1);

    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(const RecurringBillDetailScreen(), dark: dark),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(AppStrings.billOccurrencesHistoryTitle),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.billOccurrencesHistoryTitle), findsOneWidget);
    }

    final detailCtx = tester.element(find.byType(RecurringBillDetailScreen));
    final sampleSummary = detailCtrl.summary.value!;
    showBillPaymentSheet(
      context: detailCtx,
      bill: sampleSummary.bill,
      occurrence: sampleSummary.occurrences.first,
      suggestedAmount: 18500000,
      activeAccounts: const [
        AccountEntity(
          id: 1,
          name: 'بانک ملت - حساب جاری حقوقی',
          initialBalance: 150000000,
          currentBalance: 150000000,
        ),
      ],
    );
    await tester.pumpAndSettle();
    Navigator.of(detailCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    showRenewBillSheet(
      context: detailCtx,
      bill: sampleSummary.bill,
    );
    await tester.pumpAndSettle();
    Navigator.of(detailCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();
  });

  testWidgets(
      'Phase 3: Cheques tab, Add/Pass sheets, AttachmentsSection, LOAN_RECEIVED & Dashboard cheque banner survive 320x640 + 1.2x scale (Light & Dark)',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = _FakeInstallmentRepo();
    final billRepo = _FakeRecurringBillRepo();
    final chequeRepo = _FakeChequeRepo();
    final accountRepo = _FakeAccountRepo();
    final personRepo = _FakePersonRepo();
    final dashboardRepo = _FakeDashboardRepo();
    final privacyService = Get.find<PrivacyService>();

    Get.put(
      DashboardController(
        getDashboardSummaryUseCase: GetDashboardSummaryUseCase(dashboardRepo),
        themeService: Get.find<ThemeService>(),
        privacyService: privacyService,
      ),
    );
    Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        privacyService: privacyService,
      ),
    );
    Get.put(
      _createFakeBillsController(
        billRepo,
        accountRepo,
        privacyService: privacyService,
      ),
    );
    final chequesCtrl = Get.put(
      _createFakeChequesController(
        chequeRepo,
        accountRepo,
        personRepo,
        privacyService: privacyService,
      ),
    );
    await chequesCtrl.loadCheques();

    // 1) DashboardScreen redesigned calm layout (balance summary, quick actions, unified upcoming payments, compact reports) in Light & Dark
    for (final dark in [false, true]) {
      await tester.pumpWidget(_wrapTestApp(const DashboardScreen(), dark: dark));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chequeCoverageAlertTitle), findsOneWidget);
      expect(find.text(AppStrings.upcomingPaymentsTitle), findsOneWidget);
      expect(
        find.text(AppStrings.dashboardSummaryReportsTitle),
        findsOneWidget,
      );
      expect(find.textContaining('چک صادره • بانک ملی'), findsOneWidget);
      expect(find.textContaining('چک دریافتی • بانک سامان'), findsOneWidget);

      // Expand details in compact reports card
      final moreDetailsFinder = find.text(AppStrings.moreDetailsAction);
      await tester.ensureVisible(moreDetailsFinder);
      await tester.pumpAndSettle();
      await tester.tap(moreDetailsFinder);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.lessDetailsAction), findsOneWidget);
      final lessDetailsFinder = find.text(AppStrings.lessDetailsAction);
      await tester.ensureVisible(lessDetailsFinder);
      await tester.pumpAndSettle();
      await tester.tap(lessDetailsFinder);
      await tester.pumpAndSettle();

      final dashCtx = tester.element(find.byType(DashboardScreen));
      showReminderDiagnosticsSheet(
        context: dashCtx,
        notificationService: null,
        onSyncAllReminders: () async {},
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.remindersDiagnosticsTitle), findsOneWidget);
      Navigator.of(dashCtx, rootNavigator: true).pop();
      await tester.pumpAndSettle();
    }

    // 2) InstallmentsScreen 3rd sub-tab (ChequesTabWidget + coverage card + ChequeCardWidget) in Light & Dark
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(
          const InstallmentsScreen(initialSubTabIndex: 2),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chequesTabLabel), findsOneWidget);
      expect(find.textContaining('بانک ملت'), findsOneWidget);
    }

    // 3) AddEditChequeSheet & PassChequeSheet
    final chequesCtx = tester.element(find.byType(InstallmentsScreen));
    showAddEditChequeSheet(
      context: chequesCtx,
      activeAccounts: chequesCtrl.activeAccounts,
      persons: chequesCtrl.persons,
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.addChequeTitle), findsOneWidget);
    Navigator.of(chequesCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    showPassChequeSheet(
      context: chequesCtx,
      cheque: chequesCtrl.allCheques.first,
      activeAccounts: chequesCtrl.activeAccounts,
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.passChequeTitle), findsOneWidget);
    Navigator.of(chequesCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    // 4) PlanDetailScreen with AttachmentsSectionWidget & linked cheque status
    Get.put(
      PlanDetailController(
        getPlanDetailUseCase: GetInstallmentPlanDetailUseCase(repo),
        getInstallmentPaymentsUseCase: GetInstallmentPaymentsUseCase(repo),
        payInstallmentUseCase: PayInstallmentUseCase(repo),
        rollbackPaymentUseCase: RollbackInstallmentPaymentUseCase(repo),
        updateInstallmentAmountUseCase: UpdateInstallmentAmountUseCase(repo),
        earlySettlePlanUseCase: EarlySettlePlanUseCase(repo),
        undoEarlySettlementUseCase: UndoEarlySettlementUseCase(repo),
        deletePlanUseCase: DeleteInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
        getPlanAttachmentsUseCase: GetPlanAttachmentsUseCase(repo),
        addPlanAttachmentUseCase: AddPlanAttachmentUseCase(repo),
        deletePlanAttachmentUseCase: DeletePlanAttachmentUseCase(repo),
        getAllChequesUseCase: GetAllChequesUseCase(chequeRepo),
        returnChequeUseCase: ReturnChequeUseCase(chequeRepo),
        syncChequeRemindersUseCase: SyncChequeRemindersUseCase(
          chequeRepo,
          _NoopChequeReminderScheduler(),
        ),
        imageStorageService: Get.find<ImageStorageService>(),
        initialPlanId: 1,
      ),
    );
    await tester.pumpWidget(_wrapTestApp(const PlanDetailScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(AppStrings.attachmentsTitle),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.attachmentsTitle), findsOneWidget);
    expect(find.text('کپی قرارداد وام مسکن'), findsOneWidget);

    // 5) RecurringBillDetailScreen with AttachmentsSectionWidget
    final billDetailCtrl = Get.put(
      RecurringBillDetailController(
        getBillDetailUseCase: GetRecurringBillDetailUseCase(billRepo),
        payOccurrenceUseCase: PayBillOccurrenceUseCase(billRepo),
        rollbackUseCase: RollbackBillOccurrencePaymentUseCase(billRepo),
        skipUseCase: SkipBillOccurrenceUseCase(billRepo),
        unskipUseCase: UnskipBillOccurrenceUseCase(billRepo),
        updateAmountUseCase: UpdateBillOccurrenceAmountUseCase(billRepo),
        renewBillUseCase: RenewRecurringBillUseCase(billRepo),
        toggleActiveUseCase: ToggleRecurringBillActiveUseCase(billRepo),
        deleteBillUseCase: DeleteRecurringBillUseCase(billRepo),
        syncRemindersUseCase: SyncBillRemindersUseCase(
          billRepo,
          _NoopBillReminderScheduler(),
        ),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
        getExpenseCategoriesUseCase: GetExpenseCategoriesUseCase(billRepo),
        getBillAttachmentsUseCase: GetBillAttachmentsUseCase(billRepo),
        addBillAttachmentUseCase: AddBillAttachmentUseCase(billRepo),
        deleteBillAttachmentUseCase: DeleteBillAttachmentUseCase(billRepo),
        getAllChequesUseCase: GetAllChequesUseCase(chequeRepo),
        createChequeUseCase: CreateChequeUseCase(chequeRepo),
        returnChequeUseCase: ReturnChequeUseCase(chequeRepo),
        syncChequeRemindersUseCase: SyncChequeRemindersUseCase(
          chequeRepo,
          _NoopChequeReminderScheduler(),
        ),
        imageStorageService: Get.find<ImageStorageService>(),
        privacyService: privacyService,
      ),
    );
    await billDetailCtrl.loadDetail(overrideBillId: 1);
    await tester.pumpWidget(_wrapTestApp(const RecurringBillDetailScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(AppStrings.attachmentsTitle),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('قرارداد اجاره ۱۴۰۵'), findsOneWidget);
  });

  testWidgets(
      'Persons Ledger: PersonsScreen, PersonDetailScreen (items, closed period, linked commitments), & Add/Edit sheets survive 320x640 + 1.2x scale (Light & Dark)',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final personRepo = _FakePersonRepo();
    final accountRepo = _FakeAccountRepo();
    final privacyService = Get.find<PrivacyService>();

    final personsCtrl = Get.put(
      PersonsController(
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
        createPersonUseCase: CreatePersonUseCase(personRepo),
        updatePersonUseCase: UpdatePersonUseCase(personRepo),
        deletePersonUseCase: DeletePersonUseCase(personRepo),
        createPersonEntryUseCase: CreatePersonEntryUseCase(personRepo),
        closeSettlementPeriodUseCase: CloseSettlementPeriodUseCase(personRepo),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
        syncRemindersUseCase: SyncPersonRemindersUseCase(
          personRepo,
          _NoopPersonReminderScheduler(),
        ),
        privacyService: privacyService,
      ),
    );
    await personsCtrl.loadPersons();

    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(
          KeyedSubtree(
            key: ValueKey('persons_list_$dark'),
            child: const PersonsScreen(isRootTab: true),
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.personNetSummaryLabel), findsOneWidget);
      expect(find.text('محمدرضا حسینی طباطبایی'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('فروشگاه لوازم خانگی البرز'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('فروشگاه لوازم خانگی البرز'), findsOneWidget);
    }

    final personsCtx = tester.element(find.byType(PersonsScreen));
    showAddEditPersonSheet(context: personsCtx);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.addPersonTitle), findsOneWidget);
    Navigator.of(personsCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    final detailCtrl = Get.put(
      PersonDetailController(
        getPersonDetailUseCase: GetPersonDetailUseCase(personRepo),
        updatePersonUseCase: UpdatePersonUseCase(personRepo),
        deletePersonUseCase: DeletePersonUseCase(personRepo),
        createEntryUseCase: CreatePersonEntryUseCase(personRepo),
        updateEntryUseCase: UpdatePersonEntryUseCase(personRepo),
        deleteEntryUseCase: DeletePersonEntryUseCase(personRepo),
        closeSettlementUseCase: CloseSettlementPeriodUseCase(personRepo),
        reopenSettlementUseCase: ReopenSettlementPeriodUseCase(personRepo),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
        syncRemindersUseCase: SyncPersonRemindersUseCase(
          personRepo,
          _NoopPersonReminderScheduler(),
        ),
        imageStorageService: Get.find<ImageStorageService>(),
        privacyService: privacyService,
        initialPersonId: 1,
      ),
    );
    await detailCtrl.loadDetail();

    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(
          KeyedSubtree(
            key: ValueKey('person_detail_$dark'),
            child: const PersonDetailScreen(),
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('محمدرضا حسینی طباطبایی'), findsOneWidget);
      expect(find.text('پرداخت کردم'), findsNothing);
      expect(find.text('دریافت کردم'), findsNothing);
      expect(find.text('بدهکار شدم'), findsNothing);
      expect(find.text('طلبکار شدم'), findsNothing);
      expect(find.text('ثبت بدهی'), findsOneWidget);
      expect(find.text('ثبت بستانکاری'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(AppStrings.personLinkedCommitmentsTitle),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.text(AppStrings.personLinkedCommitmentsTitle),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text(AppStrings.personSettleItemAction),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.personSettleItemAction), findsAtLeastNWidgets(1));

      await tester.scrollUntilVisible(
        find.text(AppStrings.personClosedPeriodsTitle),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.personClosedPeriodsTitle), findsOneWidget);
    }

    final detailCtx = tester.element(find.byType(PersonDetailScreen));
    showAddEditPersonEntrySheet(
      context: detailCtx,
      initialType: PersonEntryType.creditIncrease,
      activeAccounts: detailCtrl.activeAccounts,
      imageStorageService: Get.find<ImageStorageService>(),
      existingEntry: detailCtrl.detail.value!.openEntries.first,
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.personEditEntryTitle), findsOneWidget);
    expect(find.text('پرداخت کردم'), findsNothing);
    expect(find.text('دریافت کردم'), findsNothing);
    expect(find.text('بدهکار شدم'), findsNothing);
    expect(find.text('طلبکار شدم'), findsNothing);
    expect(find.text('ثبت بدهی'), findsAtLeastNWidgets(1));
    expect(find.text('ثبت بستانکاری'), findsAtLeastNWidgets(1));
    Navigator.of(detailCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    // Debt settlement sheet (negative balance) with Dropdown
    showSettlePersonSheet(
      context: detailCtx,
      personName: 'فروشگاه لوازم خانگی البرز',
      currentNetBalance: -4200000,
      activeAccounts: detailCtrl.activeAccounts,
      imageStorageService: Get.find<ImageStorageService>(),
    );
    await tester.pumpAndSettle();
    expect(find.text('تاثیر لحظه‌ای در محاسبات'), findsOneWidget);
    Navigator.of(detailCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    // Per-entry settlement sheet (targetEntry) with Dropdown
    showSettlePersonSheet(
      context: detailCtx,
      personName: 'محمدرضا حسینی طباطبایی',
      currentNetBalance: 12500000,
      activeAccounts: detailCtrl.activeAccounts,
      imageStorageService: Get.find<ImageStorageService>(),
      targetEntry: detailCtrl.detail.value!.openEntries.first,
    );
    await tester.pumpAndSettle();
    expect(find.text('تاثیر لحظه‌ای در محاسبات'), findsOneWidget);
    Navigator.of(detailCtx, rootNavigator: true).pop();
    await tester.pumpAndSettle();
  });

  testWidgets(
      'Installments summary reports, PlanDetail 2-tab schedule, and Edit Plan Obx/fields work at 320x640 1.2x (Light & Dark)',
      (tester) async {
    await setPhoneViewport(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = _FakeInstallmentRepo();
    final accRepo = _FakeAccountRepo();
    final personRepo = _FakePersonRepo();
    final todayEpoch =
        JalaliDateUtils.epochFromJalali(JalaliDateUtils.todayJalali());

    // 1) InstallmentsScreen summary banner metrics
    final instCtrl = Get.put(
      InstallmentsController(
        getAllPlansUseCase: GetAllInstallmentPlansUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
      ),
    );
    await instCtrl.loadPlans();

    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(
          KeyedSubtree(
            key: ValueKey('inst_summary_$dark'),
            child: const InstallmentsScreen(),
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('مبلغ وام‌های دریافتی'), findsOneWidget);
      expect(find.text('تعداد طرح‌ها'), findsOneWidget);
      expect(find.textContaining('اقساط پرداخت‌شده:'), findsOneWidget);
    }

    // 2) PlanDetailScreen 2 tabs (NO 'همه' tab) & paid count
    final detailCtrl = Get.put(
      PlanDetailController(
        getPlanDetailUseCase: GetInstallmentPlanDetailUseCase(repo),
        getInstallmentPaymentsUseCase: GetInstallmentPaymentsUseCase(repo),
        payInstallmentUseCase: PayInstallmentUseCase(repo),
        rollbackPaymentUseCase: RollbackInstallmentPaymentUseCase(repo),
        updateInstallmentAmountUseCase: UpdateInstallmentAmountUseCase(repo),
        earlySettlePlanUseCase: EarlySettlePlanUseCase(repo),
        undoEarlySettlementUseCase: UndoEarlySettlementUseCase(repo),
        deletePlanUseCase: DeleteInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accRepo),
        imageStorageService: Get.find<ImageStorageService>(),
        initialPlanId: 1,
      ),
    );
    await detailCtrl.loadDetail();

    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _wrapTestApp(
          KeyedSubtree(
            key: ValueKey('plan_detail_tabs_$dark'),
            child: const PlanDetailScreen(),
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('جدول اقساط'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('جدول اقساط'), findsOneWidget);
      expect(find.textContaining('پرداخت‌شده:'), findsAtLeastNWidgets(1));
      expect(find.text('پرداخت‌نشده'), findsOneWidget);
      expect(find.text('پرداخت‌شده'), findsOneWidget);
      expect(find.text('همه'), findsNothing);

      // Switch to paid tab and back
      await tester.tap(find.text('پرداخت‌شده'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('پرداخت‌نشده'));
      await tester.pumpAndSettle();
    }

    // 3) Edit Mode on AddInstallmentPlanScreen: zero Obx crash, all fields loaded
    final editSummary = InstallmentPlanSummaryEntity(
      plan: InstallmentPlanEntity(
        id: 77,
        category: InstallmentCategory.bankLoan,
        subType: InstallmentSubType.bankGeneral,
        paymentMethod: InstallmentPaymentMethod.cheque,
        title: 'وام ودیعه مسکن تست ویرایش',
        providerName: 'بانک ملت',
        personId: 1,
        principalAmount: 150000000,
        downPayment: 10000000,
        upfrontFee: 2500000,
        interestRate: 18,
        disbursementDate: todayEpoch,
        defaultAccountId: 1,
        totalAmount: 180000000,
        totalCount: 12,
        referenceCode: 'LN-998877',
        penaltyRate: 24,
        reminderDays: const [7, 3, 1],
        note: 'یادداشت تستی ویرایش وام',
        createdAt: 1700000000000,
      ),
      installments: [
        InstallmentEntity(
          id: 501,
          planId: 77,
          installmentNumber: 1,
          amount: 15000000,
          paidAmount: 15000000,
          dueDate: todayEpoch,
        ),
        InstallmentEntity(
          id: 502,
          planId: 77,
          installmentNumber: 2,
          amount: 15000000,
          paidAmount: 0,
          dueDate: todayEpoch,
        ),
      ],
    );

    Get.routing.args = editSummary;
    final editCtrl = Get.put(
      AddInstallmentPlanController(
        createPlanUseCase: CreateInstallmentPlanUseCase(repo),
        syncRemindersUseCase:
            SyncInstallmentRemindersUseCase(repo, _NoopReminderScheduler()),
        getActiveAccountsUseCase: GetActiveAccountsUseCase(accRepo),
        getAllPersonsUseCase: GetAllPersonsUseCase(personRepo),
      ),
    );
    expect(editCtrl.isEditMode, isTrue);
    expect(editCtrl.parsedPrincipalAmount.value, 150000000);
    expect(editCtrl.titleController.text, 'وام ودیعه مسکن تست ویرایش');
    expect(editCtrl.providerController.text, 'بانک ملت');
    expect(editCtrl.interestRateController.text, '18');
    expect(editCtrl.penaltyRateController.text, '24');
    expect(editCtrl.referenceCodeController.text, 'LN-998877');
    expect(editCtrl.noteController.text, 'یادداشت تستی ویرایش وام');
    expect(editCtrl.selectedAccountId.value, 1);
    expect(editCtrl.selectedPersonId.value, 1);
    expect(editCtrl.hasDisbursementDate.value, isTrue);

    await tester.pumpWidget(_wrapTestApp(const AddInstallmentPlanScreen()));
    await tester.pumpAndSettle();

    // First scroll to Section 4 due date picker & test changing it
    await tester.scrollUntilVisible(
      find.textContaining('تاریخ سررسید قسط بعدی'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('تاریخ سررسید قسط بعدی'), findsOneWidget);
    editCtrl.setFirstDueJalali(
      JalaliDateUtils.addDays(editCtrl.firstDueJalali.value, 5),
    );
    await tester.pumpAndSettle();
    expect(editCtrl.hasEditDueDateChanged.value, isTrue);

    // Then scroll all the way down through Section 5 & Save button
    await tester.scrollUntilVisible(
      find.text(AppStrings.save),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.save), findsOneWidget);
    expect(find.text('یادداشت تستی ویرایش وام'), findsOneWidget);
    expect(find.text('LN-998877'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
