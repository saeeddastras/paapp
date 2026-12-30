import 'package:paapp/features/installments/data/datasources/installment_dao.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';

class InstallmentLocalDataSource {
  final InstallmentDao _dao;

  const InstallmentLocalDataSource(this._dao);

  Future<List<InstallmentPlan>> getAllPlans() => _dao.getAllPlans();

  Future<InstallmentPlan?> getPlanById(int planId) => _dao.getPlanById(planId);

  Future<List<PlanGuarantee>> getAllGuarantees() => _dao.getAllGuarantees();

  Future<List<PlanGuarantee>> getGuaranteesByPlan(int planId) =>
      _dao.getGuaranteesByPlan(planId);

  Future<List<Installment>> getAllInstallments() => _dao.getAllInstallments();

  Future<List<Installment>> getInstallmentsByPlan(int planId) =>
      _dao.getInstallmentsByPlan(planId);

  Future<List<Installment>> getUnpaidInstallments() =>
      _dao.getUnpaidInstallments();

  Future<List<Installment>> getOverdueInstallments(int nowEpoch) =>
      _dao.getOverdueInstallments(nowEpoch);

  Future<List<InstallmentPayment>> getPaymentsByInstallment(
    int installmentId,
  ) =>
      _dao.getPaymentsByInstallment(installmentId);

  Future<List<InstallmentPayment>> getPaymentsByPlan(int planId) =>
      _dao.getPaymentsByPlan(planId);

  Future<List<InstallmentPayment>> getEarlySettlementPaymentsByPlan(
    int planId,
  ) =>
      _dao.getEarlySettlementPaymentsByPlan(planId);

  Future<int> createPlanWithInstallments(
    InstallmentPlan plan,
    List<Installment> Function(int planId) buildRows, {
    required int createdAt,
    String initialPaymentNote = 'پرداخت قبلی (ثبت اولیه وام)',
    List<PlanGuarantee> Function(int planId)? buildGuarantees,
    int? depositLoanToAccountId,
    String? loanTxNote,
    bool autoCreateCheques = false,
    bool isSayadRegistered = true,
    int? chequeAccountId,
  }) =>
      _dao.createPlanWithInstallments(
        plan,
        buildRows,
        createdAt,
        initialPaymentNote,
        buildGuarantees,
        depositLoanToAccountId,
        loanTxNote,
        autoCreateCheques,
        isSayadRegistered,
        chequeAccountId,
      );

  Future<void> updatePlan(InstallmentPlan plan) =>
      _dao.updatePlanAndRefreshCompletion(plan);

  Future<void> updatePlanMetadataAtomic(
    InstallmentPlan updatedPlan,
    List<PlanGuarantee> guarantees, {
    Map<int, int> updatedDueDatesByInstallmentId = const {},
  }) =>
      _dao.updatePlanMetadataAtomic(
        updatedPlan,
        guarantees,
        updatedDueDatesByInstallmentId,
      );

  Future<void> batchUpdateSayadiIdsAtomic(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  ) =>
      _dao.batchUpdateSayadiIdsAtomic(planId, sayadiByInstallmentId);

  Future<void> setPlanCancelledAtomic(int planId, bool cancelled) =>
      _dao.setPlanCancelledAtomic(planId, cancelled);

  Future<List<String>> deletePlanAndCollectOrphanReceipts(int planId) =>
      _dao.deletePlanAndCollectReceiptsAtomic(planId);

  Future<void> updateInstallmentAmount({
    required int installmentId,
    required int newAmount,
    required bool applyToFollowingUnpaid,
    String? chequeSayadiId,
    String? note,
  }) =>
      _dao.updateInstallmentAmountAtomic(
        installmentId,
        newAmount,
        applyToFollowingUnpaid,
        chequeSayadiId,
        note,
      );

  Future<int> payInstallmentAtomic({
    required int installmentId,
    required int amount,
    required int paidDate,
    int? accountId,
    String? txNote,
    String? trackingCode,
    String? receiptPath,
    String? note,
    required int createdAt,
  }) =>
      _dao.payInstallmentAtomic(
        installmentId,
        amount,
        paidDate,
        accountId,
        txNote,
        trackingCode,
        receiptPath,
        note,
        createdAt,
      );

  Future<String?> rollbackPaymentAtomic(int paymentId) async {
    final path = await _dao.rollbackPaymentAtomic(paymentId);
    return path.isEmpty ? null : path;
  }

  Future<List<PlanAttachment>> getAttachmentsByPlan(int planId) =>
      _dao.getAttachmentsByPlan(planId);

  Future<int> insertAttachment(PlanAttachment attachment) =>
      _dao.insertAttachment(attachment);

  Future<String?> deleteAttachmentAndCollectOrphan(int attachmentId) async {
    final path = await _dao.deleteAttachmentAndCollectOrphanAtomic(attachmentId);
    return path.isEmpty ? null : path;
  }

  Future<bool> isReceiptPathReferenced(String receiptPath) async {
    final payments = await _dao.getPaymentsByReceiptPath(receiptPath);
    if (payments.isNotEmpty) return true;
    final txs = await _dao.getTransactionsByReceiptPath(receiptPath);
    if (txs.isNotEmpty) return true;
    final attachments = await _dao.getAttachmentsByFilePath(receiptPath);
    if (attachments.isNotEmpty) return true;
    final cheques = await _dao.getChequesByReceiptPath(receiptPath);
    if (cheques.isNotEmpty) return true;
    final billOccs = await _dao.getBillOccurrencesByReceiptPath(receiptPath);
    return billOccs.isNotEmpty;
  }

  Future<void> earlySettlePlanAtomic({
    required int planId,
    required int discountAmount,
    required int paidDate,
    int? accountId,
    String? txNote,
    String? trackingCode,
    String? note,
    required int createdAt,
  }) =>
      _dao.earlySettlePlanAtomic(
        planId,
        discountAmount,
        paidDate,
        accountId,
        txNote,
        trackingCode,
        note,
        createdAt,
      );

  Future<void> undoEarlySettlementAtomic(int planId) =>
      _dao.undoEarlySettlementAtomic(planId);
}
