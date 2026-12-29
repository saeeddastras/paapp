import 'package:get/get.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/cheques/domain/usecases/create_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/add_bill_attachment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_bill_attachment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_recurring_bill_usecase.dart';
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

class RecurringBillDetailController extends GetxController {
  final GetRecurringBillDetailUseCase _getBillDetailUseCase;
  final PayBillOccurrenceUseCase _payOccurrenceUseCase;
  final RollbackBillOccurrencePaymentUseCase _rollbackUseCase;
  final SkipBillOccurrenceUseCase _skipUseCase;
  final UnskipBillOccurrenceUseCase _unskipUseCase;
  final UpdateBillOccurrenceAmountUseCase _updateAmountUseCase;
  final RenewRecurringBillUseCase _renewBillUseCase;
  final ToggleRecurringBillActiveUseCase _toggleActiveUseCase;
  final DeleteRecurringBillUseCase _deleteBillUseCase;
  final SyncBillRemindersUseCase _syncRemindersUseCase;
  final GetActiveAccountsUseCase _getActiveAccountsUseCase;
  final GetAllPersonsUseCase _getAllPersonsUseCase;
  final GetExpenseCategoriesUseCase _getExpenseCategoriesUseCase;
  final GetBillAttachmentsUseCase? _getBillAttachmentsUseCase;
  final AddBillAttachmentUseCase? _addBillAttachmentUseCase;
  final DeleteBillAttachmentUseCase? _deleteBillAttachmentUseCase;
  final GetAllChequesUseCase? _getAllChequesUseCase;
  final CreateChequeUseCase? _createChequeUseCase;
  final ReturnChequeUseCase? _returnChequeUseCase;
  final SyncChequeRemindersUseCase? _syncChequeRemindersUseCase;
  final ImageStorageService _imageStorageService;
  final PrivacyService? _privacyService;

  RecurringBillDetailController({
    required GetRecurringBillDetailUseCase getBillDetailUseCase,
    required PayBillOccurrenceUseCase payOccurrenceUseCase,
    required RollbackBillOccurrencePaymentUseCase rollbackUseCase,
    required SkipBillOccurrenceUseCase skipUseCase,
    required UnskipBillOccurrenceUseCase unskipUseCase,
    required UpdateBillOccurrenceAmountUseCase updateAmountUseCase,
    required RenewRecurringBillUseCase renewBillUseCase,
    required ToggleRecurringBillActiveUseCase toggleActiveUseCase,
    required DeleteRecurringBillUseCase deleteBillUseCase,
    required SyncBillRemindersUseCase syncRemindersUseCase,
    required GetActiveAccountsUseCase getActiveAccountsUseCase,
    required GetAllPersonsUseCase getAllPersonsUseCase,
    required GetExpenseCategoriesUseCase getExpenseCategoriesUseCase,
    GetBillAttachmentsUseCase? getBillAttachmentsUseCase,
    AddBillAttachmentUseCase? addBillAttachmentUseCase,
    DeleteBillAttachmentUseCase? deleteBillAttachmentUseCase,
    GetAllChequesUseCase? getAllChequesUseCase,
    CreateChequeUseCase? createChequeUseCase,
    ReturnChequeUseCase? returnChequeUseCase,
    SyncChequeRemindersUseCase? syncChequeRemindersUseCase,
    required ImageStorageService imageStorageService,
    PrivacyService? privacyService,
  })  : _getBillDetailUseCase = getBillDetailUseCase,
        _payOccurrenceUseCase = payOccurrenceUseCase,
        _rollbackUseCase = rollbackUseCase,
        _skipUseCase = skipUseCase,
        _unskipUseCase = unskipUseCase,
        _updateAmountUseCase = updateAmountUseCase,
        _renewBillUseCase = renewBillUseCase,
        _toggleActiveUseCase = toggleActiveUseCase,
        _deleteBillUseCase = deleteBillUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _getAllPersonsUseCase = getAllPersonsUseCase,
        _getExpenseCategoriesUseCase = getExpenseCategoriesUseCase,
        _getBillAttachmentsUseCase = getBillAttachmentsUseCase,
        _addBillAttachmentUseCase = addBillAttachmentUseCase,
        _deleteBillAttachmentUseCase = deleteBillAttachmentUseCase,
        _getAllChequesUseCase = getAllChequesUseCase,
        _createChequeUseCase = createChequeUseCase,
        _returnChequeUseCase = returnChequeUseCase,
        _syncChequeRemindersUseCase = syncChequeRemindersUseCase,
        _imageStorageService = imageStorageService,
        _privacyService = privacyService;

  final Rxn<RecurringBillSummaryEntity> summary =
      Rxn<RecurringBillSummaryEntity>();
  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxList<PersonEntity> persons = <PersonEntity>[].obs;
  final RxList<ExpenseCategoryEntity> categories =
      <ExpenseCategoryEntity>[].obs;
  final RxList<PlanAttachmentEntity> attachments = <PlanAttachmentEntity>[].obs;
  final RxMap<int, ChequeEntity> linkedChequesByOccurrence =
      <int, ChequeEntity>{}.obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  int _billId = 0;

  int get billId => _billId;

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  String? personNameFor(int? personId) {
    if (personId == null) return null;
    for (final p in persons) {
      if (p.id == personId) return p.name;
    }
    return null;
  }

  String? categoryNameFor(int? categoryId) {
    if (categoryId == null) return null;
    for (final c in categories) {
      if (c.id == categoryId) return c.name;
    }
    return null;
  }

  String? accountNameFor(int? accountId) {
    if (accountId == null) return null;
    for (final a in activeAccounts) {
      if (a.id == accountId) return a.name;
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is int) {
      _billId = arg;
    } else if (arg is RecurringBillSummaryEntity) {
      _billId = arg.bill.id ?? 0;
      summary.value = arg;
    }
    loadDetail();
  }

  Future<void> loadDetail({int? overrideBillId}) async {
    if (overrideBillId != null) _billId = overrideBillId;
    if (_billId <= 0) {
      errorMessage.value = 'شناسه هزینه ثابت نامعتبر است';
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    final accRes = await _getActiveAccountsUseCase();
    if (accRes is Success<List<AccountEntity>>) {
      activeAccounts.assignAll(accRes.data);
    }

    final personsRes = await _getAllPersonsUseCase();
    if (personsRes is Success<List<PersonEntity>>) {
      persons.assignAll(personsRes.data);
    }

    final catsRes = await _getExpenseCategoriesUseCase();
    if (catsRes is Success<List<ExpenseCategoryEntity>>) {
      categories.assignAll(catsRes.data);
    }

    final res = await _getBillDetailUseCase(_billId);
    switch (res) {
      case Success(:final data):
        summary.value = data;
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    if (_getBillAttachmentsUseCase != null) {
      final attRes = await _getBillAttachmentsUseCase(_billId);
      if (attRes case Success(:final data)) {
        attachments.assignAll(data);
      }
    }

    if (_getAllChequesUseCase != null) {
      final chRes = await _getAllChequesUseCase();
      if (chRes case Success(:final data)) {
        final occIds = {
          for (final o in summary.value?.occurrences ?? const [])
            if (o.id != null) o.id!,
        };
        final map = <int, ChequeEntity>{};
        for (final ch in data) {
          final occId = ch.billOccurrenceId;
          if (occId == null || !occIds.contains(occId)) continue;
          final existing = map[occId];
          if (existing == null ||
              (ch.isActiveCommitment && !existing.isActiveCommitment)) {
            map[occId] = ch;
          }
        }
        linkedChequesByOccurrence.assignAll(map);
      }
    }

    isLoading.value = false;
  }

  ChequeEntity? chequeForOccurrence(int occId) {
    return linkedChequesByOccurrence[occId];
  }

  Future<Result<int>> addAttachment({
    required PlanAttachmentKind kind,
    String? title,
    required String localSourcePath,
  }) async {
    final useCase = _addBillAttachmentUseCase;
    if (useCase == null) {
      return const Err(UnexpectedFailure('امکان افزودن سند در دسترس نیست'));
    }
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    String? storedPath;
    try {
      storedPath = await _imageStorageService.saveCompressedReceipt(
        localSourcePath,
      );
      if (storedPath == null) {
        return const Err(ValidationFailure('خطا در پردازش و فشرده‌سازی تصویر'));
      }
      final res = await useCase(
        billId: _billId,
        kind: kind,
        title: title,
        filePath: storedPath,
      );
      if (res is Success<int>) {
        await loadDetail();
      } else {
        await _imageStorageService.deleteReceipt(storedPath);
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> deleteAttachment(int attachmentId) async {
    final useCase = _deleteBillAttachmentUseCase;
    if (useCase == null) {
      return const Err(UnexpectedFailure('امکان حذف سند در دسترس نیست'));
    }
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await useCase(attachmentId);
      if (res is Success<void>) {
        await loadDetail();
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<int>> createLinkedChequeForOccurrence({
    required int occurrenceId,
    required ChequeType type,
    String? sayadiId,
    required int amount,
    required int dueDateEpoch,
    required String bankName,
    int? accountId,
    int? personId,
    bool isSayadRegistered = true,
    String? localReceiptSourcePath,
    String? note,
  }) async {
    final useCase = _createChequeUseCase;
    if (useCase == null) {
      return const Err(UnexpectedFailure('امکان ثبت چک در دسترس نیست'));
    }
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    String? storedPath;
    try {
      if (localReceiptSourcePath != null &&
          localReceiptSourcePath.trim().isNotEmpty) {
        storedPath = await _imageStorageService.saveCompressedReceipt(
          localReceiptSourcePath,
        );
      }
      final res = await useCase(
        CreateChequeParams(
          type: type,
          sayadiId: sayadiId,
          amount: amount,
          dueDateEpoch: dueDateEpoch,
          bankName: bankName,
          accountId: accountId,
          personId: personId,
          billOccurrenceId: occurrenceId,
          isSayadRegistered: isSayadRegistered,
          receiptPath: storedPath,
          note: note,
        ),
      );
      if (res is Success<int>) {
        await _syncChequeRemindersUseCase?.call();
        await _afterMutation();
      } else if (storedPath != null) {
        await _imageStorageService.deleteReceipt(storedPath);
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> returnLinkedCheque(int chequeId) async {
    final useCase = _returnChequeUseCase;
    if (useCase == null) {
      return const Err(UnexpectedFailure('امکان تغییر وضعیت چک در دسترس نیست'));
    }
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await useCase(
        chequeId,
        note: 'استرداد پس از پرداخت مستقیم دوره هزینه ثابت',
      );
      if (res is Success<void>) {
        await _syncChequeRemindersUseCase?.call();
        await _afterMutation();
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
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
      await _afterMutation();
    } else if (storedPath != null) {
      await _imageStorageService.deleteReceipt(storedPath);
    }
    return res;
  }

  Future<Result<String?>> rollbackPayment(int occurrenceId) async {
    final res = await _rollbackUseCase(occurrenceId);
    if (res is Success<String?>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<void>> skipOccurrence(int occurrenceId) async {
    final res = await _skipUseCase(occurrenceId);
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<void>> unskipOccurrence(int occurrenceId) async {
    final res = await _unskipUseCase(occurrenceId);
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<void>> updateOccurrenceAmount({
    required int occurrenceId,
    required int newExpectedAmount,
    String? note,
  }) async {
    final res = await _updateAmountUseCase(
      occurrenceId: occurrenceId,
      newExpectedAmount: newExpectedAmount,
      note: note,
    );
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<int>> renewBill(RenewRecurringBillParams params) async {
    final res = await _renewBillUseCase(params);
    if (res is Success<int>) {
      _billId = res.data;
      await _afterMutation();
    }
    return res;
  }

  Future<Result<void>> toggleActive(bool isActive) async {
    if (_billId <= 0) {
      return const Err(ValidationFailure('شناسه هزینه ثابت نامعتبر است'));
    }
    final res = await _toggleActiveUseCase(_billId, isActive);
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<List<String>>> deleteBill() async {
    final res = await _deleteBillUseCase(_billId);
    if (res is Success<List<String>>) {
      await _syncRemindersUseCase();
      _refreshDashboardIfRegistered();
    }
    return res;
  }

  Future<void> _afterMutation() async {
    await loadDetail();
    await _syncRemindersUseCase();
    _refreshDashboardIfRegistered();
  }

  void _refreshDashboardIfRegistered() {
    if (Get.isRegistered<ChequesController>()) {
      Get.find<ChequesController>().loadCheques();
    }
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadSummary();
    }
  }
}
