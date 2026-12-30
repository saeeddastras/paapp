import 'package:get/get.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/usecases/add_plan_attachment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/batch_update_sayadi_ids_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/cancel_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/delete_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/delete_plan_attachment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/early_settle_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_installment_payments_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_installment_plan_detail_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_plan_attachments_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/pay_installment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/rollback_installment_payment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/undo_early_settlement_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_amount_usecase.dart';
import 'package:paapp/features/installments/presentation/services/installment_pdf_exporter.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';

class PlanDetailController extends GetxController {
  final GetInstallmentPlanDetailUseCase _getPlanDetailUseCase;
  final GetInstallmentPaymentsUseCase _getInstallmentPaymentsUseCase;
  final PayInstallmentUseCase _payInstallmentUseCase;
  final RollbackInstallmentPaymentUseCase _rollbackPaymentUseCase;
  final UpdateInstallmentAmountUseCase _updateInstallmentAmountUseCase;
  final BatchUpdateSayadiIdsUseCase? _batchUpdateSayadiIdsUseCase;
  final CancelInstallmentPlanUseCase? _cancelPlanUseCase;
  final EarlySettlePlanUseCase _earlySettlePlanUseCase;
  final UndoEarlySettlementUseCase _undoEarlySettlementUseCase;
  final DeleteInstallmentPlanUseCase _deletePlanUseCase;
  final SyncInstallmentRemindersUseCase _syncRemindersUseCase;
  final GetActiveAccountsUseCase _getActiveAccountsUseCase;
  final GetAllPersonsUseCase? _getAllPersonsUseCase;
  final GetPlanAttachmentsUseCase? _getPlanAttachmentsUseCase;
  final AddPlanAttachmentUseCase? _addPlanAttachmentUseCase;
  final DeletePlanAttachmentUseCase? _deletePlanAttachmentUseCase;
  final GetAllChequesUseCase? _getAllChequesUseCase;
  final ReturnChequeUseCase? _returnChequeUseCase;
  final SyncChequeRemindersUseCase? _syncChequeRemindersUseCase;
  final ImageStorageService _imageStorageService;
  final int? _initialPlanId;

  PlanDetailController({
    required GetInstallmentPlanDetailUseCase getPlanDetailUseCase,
    required GetInstallmentPaymentsUseCase getInstallmentPaymentsUseCase,
    required PayInstallmentUseCase payInstallmentUseCase,
    required RollbackInstallmentPaymentUseCase rollbackPaymentUseCase,
    required UpdateInstallmentAmountUseCase updateInstallmentAmountUseCase,
    BatchUpdateSayadiIdsUseCase? batchUpdateSayadiIdsUseCase,
    CancelInstallmentPlanUseCase? cancelPlanUseCase,
    required EarlySettlePlanUseCase earlySettlePlanUseCase,
    required UndoEarlySettlementUseCase undoEarlySettlementUseCase,
    required DeleteInstallmentPlanUseCase deletePlanUseCase,
    required SyncInstallmentRemindersUseCase syncRemindersUseCase,
    required GetActiveAccountsUseCase getActiveAccountsUseCase,
    GetAllPersonsUseCase? getAllPersonsUseCase,
    GetPlanAttachmentsUseCase? getPlanAttachmentsUseCase,
    AddPlanAttachmentUseCase? addPlanAttachmentUseCase,
    DeletePlanAttachmentUseCase? deletePlanAttachmentUseCase,
    GetAllChequesUseCase? getAllChequesUseCase,
    ReturnChequeUseCase? returnChequeUseCase,
    SyncChequeRemindersUseCase? syncChequeRemindersUseCase,
    required ImageStorageService imageStorageService,
    int? initialPlanId,
  })  : _getPlanDetailUseCase = getPlanDetailUseCase,
        _getInstallmentPaymentsUseCase = getInstallmentPaymentsUseCase,
        _payInstallmentUseCase = payInstallmentUseCase,
        _rollbackPaymentUseCase = rollbackPaymentUseCase,
        _updateInstallmentAmountUseCase = updateInstallmentAmountUseCase,
        _batchUpdateSayadiIdsUseCase = batchUpdateSayadiIdsUseCase,
        _cancelPlanUseCase = cancelPlanUseCase,
        _earlySettlePlanUseCase = earlySettlePlanUseCase,
        _undoEarlySettlementUseCase = undoEarlySettlementUseCase,
        _deletePlanUseCase = deletePlanUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _getAllPersonsUseCase = getAllPersonsUseCase,
        _getPlanAttachmentsUseCase = getPlanAttachmentsUseCase,
        _addPlanAttachmentUseCase = addPlanAttachmentUseCase,
        _deletePlanAttachmentUseCase = deletePlanAttachmentUseCase,
        _getAllChequesUseCase = getAllChequesUseCase,
        _returnChequeUseCase = returnChequeUseCase,
        _syncChequeRemindersUseCase = syncChequeRemindersUseCase,
        _imageStorageService = imageStorageService,
        _initialPlanId = initialPlanId;

  late final int planId;

  final Rxn<InstallmentPlanSummaryEntity> planSummary =
      Rxn<InstallmentPlanSummaryEntity>();
  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxMap<int, List<InstallmentPaymentEntity>> paymentsByInstallment =
      <int, List<InstallmentPaymentEntity>>{}.obs;
  final RxList<PlanAttachmentEntity> attachments = <PlanAttachmentEntity>[].obs;
  final RxMap<int, ChequeEntity> linkedChequesByInstallment =
      <int, ChequeEntity>{}.obs;
  final RxnString linkedPersonName = RxnString();

  final RxInt selectedScheduleTab = 0.obs;
  bool _didInitScheduleTab = false;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  void setScheduleTab(int index) {
    final clamped = index == 1 ? 1 : 0;
    if (selectedScheduleTab.value == clamped) return;
    selectedScheduleTab.value = clamped;
  }

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    planId = _initialPlanId ?? (arg is int ? arg : 0);
    loadDetail();
  }

  Future<void> loadDetail() async {
    isLoading.value = true;
    errorMessage.value = null;

    final detailFuture = _getPlanDetailUseCase(planId);
    final paymentsFuture = _getInstallmentPaymentsUseCase.byPlan(planId);
    final accountsFuture = _getActiveAccountsUseCase();
    final Future<Result<List<PersonEntity>>>? personsFuture =
        _getAllPersonsUseCase != null ? _getAllPersonsUseCase() : null;
    final Future<Result<List<PlanAttachmentEntity>>>? attachmentsFuture =
        _getPlanAttachmentsUseCase != null
            ? _getPlanAttachmentsUseCase(planId)
            : null;
    final Future<Result<List<ChequeEntity>>>? chequesFuture =
        _getAllChequesUseCase != null ? _getAllChequesUseCase() : null;

    final detailResult = await detailFuture;
    switch (detailResult) {
      case Success(:final data):
        planSummary.value = data;
        if (!_didInitScheduleTab) {
          final hasOpen = data.openInstallmentsCount > 0;
          final hasPaid = data.paidCount > 0;
          selectedScheduleTab.value = (!hasOpen && hasPaid) ? 1 : 0;
          _didInitScheduleTab = true;
        }
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    final paymentsResult = await paymentsFuture;
    if (paymentsResult case Success(:final data)) {
      final grouped = <int, List<InstallmentPaymentEntity>>{};
      for (final p in data) {
        grouped.putIfAbsent(p.installmentId, () => []).add(p);
      }
      paymentsByInstallment.assignAll(grouped);
    }

    final accountsResult = await accountsFuture;
    if (accountsResult case Success(:final data)) {
      activeAccounts.assignAll(data);
    }

    if (attachmentsFuture != null) {
      final attRes = await attachmentsFuture;
      if (attRes case Success(:final data)) {
        attachments.assignAll(data);
      }
    }

    if (chequesFuture != null) {
      final chRes = await chequesFuture;
      if (chRes case Success(:final data)) {
        final instIds = {
          for (final i in planSummary.value?.installments ?? const [])
            if (i.id != null) i.id!,
        };
        final map = <int, ChequeEntity>{};
        for (final ch in data) {
          final instId = ch.installmentId;
          if (instId == null || !instIds.contains(instId)) continue;
          final existing = map[instId];
          if (existing == null ||
              (ch.isActiveCommitment && !existing.isActiveCommitment)) {
            map[instId] = ch;
          }
        }
        linkedChequesByInstallment.assignAll(map);
      }
    }

    final personId = planSummary.value?.plan.personId;
    if (personId != null && personsFuture != null) {
      final personsResult = await personsFuture;
      if (personsResult case Success(:final data)) {
        String? found;
        for (final p in data) {
          if (p.id == personId) {
            found = p.name;
            break;
          }
        }
        linkedPersonName.value = found;
      }
    } else {
      linkedPersonName.value = null;
    }

    isLoading.value = false;
  }

  ChequeEntity? chequeForInstallment(int installmentId) {
    return linkedChequesByInstallment[installmentId];
  }

  Future<Result<int>> addAttachment({
    required PlanAttachmentKind kind,
    String? title,
    required String localSourcePath,
  }) async {
    final useCase = _addPlanAttachmentUseCase;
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
        planId: planId,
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
    final useCase = _deletePlanAttachmentUseCase;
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
        note: 'استرداد پس از پرداخت نقدی/کارت‌خوان قسط',
      );
      if (res is Success<void>) {
        await _syncChequeRemindersUseCase?.call();
        await loadDetail();
        _refreshRelatedControllers();
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  void _refreshRelatedControllers() {
    if (Get.isRegistered<ChequesController>()) {
      Get.find<ChequesController>().loadCheques();
    }
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadSummary();
    }
  }

  String? accountTitleFor(int? accountId) {
    if (accountId == null) return null;
    for (final acc in activeAccounts) {
      if (acc.id == accountId) return acc.name;
    }
    return null;
  }

  List<InstallmentPaymentEntity> paymentsFor(int installmentId) {
    return paymentsByInstallment[installmentId] ?? const [];
  }

  bool hasReceiptFor(int installmentId) {
    return paymentsFor(installmentId)
        .any((p) => p.receiptPath != null && p.receiptPath!.isNotEmpty);
  }

  Future<Result<int>> payInstallment({
    required int installmentId,
    required int amount,
    required int paidDateEpoch,
    int? accountId,
    String? trackingCode,
    String? localReceiptSourcePath,
    String? note,
  }) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      String? storedReceiptPath;
      if (localReceiptSourcePath != null &&
          localReceiptSourcePath.isNotEmpty) {
        storedReceiptPath = await _imageStorageService.saveCompressedReceipt(
          localReceiptSourcePath,
        );
      }

      final result = await _payInstallmentUseCase(
        PayInstallmentParams(
          installmentId: installmentId,
          amount: amount,
          paidDateEpoch: paidDateEpoch,
          accountId: accountId,
          trackingCode: trackingCode?.trim().isEmpty ?? true
              ? null
              : trackingCode?.trim(),
          receiptPath: storedReceiptPath,
          note: note?.trim().isEmpty ?? true ? null : note?.trim(),
        ),
      );

      if (result is Success<int>) {
        await _syncRemindersUseCase();
        await loadDetail();
      } else if (storedReceiptPath != null) {
        await _imageStorageService.deleteReceipt(storedReceiptPath);
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<String?>> rollbackPayment(int paymentId) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await _rollbackPaymentUseCase(paymentId);
      if (result is Success<String?>) {
        await _syncRemindersUseCase();
        await loadDetail();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> updateInstallmentAmount({
    required int installmentId,
    required int newAmount,
    required bool applyToFollowingUnpaid,
    String? chequeSayadiId,
    String? note,
  }) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await _updateInstallmentAmountUseCase(
        UpdateInstallmentAmountParams(
          installmentId: installmentId,
          newAmount: newAmount,
          applyToFollowingUnpaid: applyToFollowingUnpaid,
          chequeSayadiId: chequeSayadiId?.trim().isEmpty ?? true
              ? null
              : chequeSayadiId?.trim(),
          note: note?.trim().isEmpty ?? true ? null : note?.trim(),
        ),
      );
      if (result is Success<void>) {
        await _syncRemindersUseCase();
        await loadDetail();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> batchUpdateSayadiIds(
    Map<int, String?> sayadiByInstallmentId,
  ) async {
    final useCase = _batchUpdateSayadiIdsUseCase;
    if (useCase == null) {
      return const Err(UnexpectedFailure('امکان ثبت سریالی چک در دسترس نیست'));
    }
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await useCase(
        planId: planId,
        sayadiByInstallmentId: sayadiByInstallmentId,
      );
      if (result is Success<void>) {
        await _syncRemindersUseCase();
        await _syncChequeRemindersUseCase?.call();
        await loadDetail();
        _refreshRelatedControllers();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> toggleCancelPlan(bool cancelled) async {
    final useCase = _cancelPlanUseCase;
    if (useCase == null) {
      return const Err(UnexpectedFailure('امکان تغییر وضعیت طرح در دسترس نیست'));
    }
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await useCase(planId: planId, cancelled: cancelled);
      if (result is Success<void>) {
        await _syncRemindersUseCase();
        await loadDetail();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> earlySettlePlan({
    required int discountAmount,
    required int paidDateEpoch,
    int? accountId,
    String? trackingCode,
    String? note,
  }) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await _earlySettlePlanUseCase(
        EarlySettlePlanParams(
          planId: planId,
          discountAmount: discountAmount,
          paidDateEpoch: paidDateEpoch,
          accountId: accountId,
          trackingCode: trackingCode?.trim().isEmpty ?? true
              ? null
              : trackingCode?.trim(),
          note: note?.trim().isEmpty ?? true ? null : note?.trim(),
        ),
      );
      if (result is Success<void>) {
        await _syncRemindersUseCase();
        await loadDetail();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> undoEarlySettlement() async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await _undoEarlySettlementUseCase(planId);
      if (result is Success<void>) {
        await _syncRemindersUseCase();
        await loadDetail();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<List<String>>> deletePlan() async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final result = await _deletePlanUseCase(planId);
      if (result is Success<List<String>>) {
        await _syncRemindersUseCase();
      }
      return result;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> exportPdfReport() async {
    final summary = planSummary.value;
    if (summary == null) {
      return const Err(UnexpectedFailure('اطلاعات طرح بارگذاری نشده است'));
    }
    try {
      await InstallmentPdfExporter.sharePlanReport(
        summary,
        linkedPersonName: linkedPersonName.value,
        defaultAccountTitle: accountTitleFor(summary.plan.defaultAccountId),
      );
      return const Success(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  int todayNormalizedEpoch() {
    return JalaliDateUtils.epochFromJalali(JalaliDateUtils.todayJalali());
  }
}
