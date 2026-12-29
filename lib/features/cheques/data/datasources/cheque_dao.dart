import 'dart:math' as math;

import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';

@dao
abstract class ChequeDao {
  @Query(
    "SELECT * FROM cheques ORDER BY CASE WHEN status = 'BOUNCED' THEN 0 WHEN status = 'PENDING' THEN 1 WHEN status = 'RETURNED' THEN 2 ELSE 3 END ASC, due_date ASC, id DESC",
  )
  Future<List<Cheque>> getAllCheques();

  @Query('SELECT * FROM cheques WHERE id = :id')
  Future<Cheque?> getChequeById(int id);

  @Query(
    "SELECT * FROM cheques WHERE type = 'ISSUED' AND status IN ('PENDING', 'BOUNCED') AND installment_id IS NULL AND bill_occurrence_id IS NULL AND due_date <= :maxDueEpoch ORDER BY due_date ASC",
  )
  Future<List<Cheque>> getPendingNonInstallmentIssuedChequesUpTo(
    int maxDueEpoch,
  );

  @Query(
    "SELECT * FROM cheques WHERE type = 'ISSUED' AND status = 'PENDING' ORDER BY due_date ASC",
  )
  Future<List<Cheque>> getPendingIssuedCheques();

  @Query('SELECT * FROM cheques WHERE installment_id = :installmentId')
  Future<List<Cheque>> getChequesByInstallment(int installmentId);

  @Query('SELECT * FROM cheques WHERE bill_occurrence_id = :billOccurrenceId')
  Future<List<Cheque>> getChequesByBillOccurrence(int billOccurrenceId);

  @Query('SELECT * FROM cheques WHERE receipt_path = :receiptPath')
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath);

  @insert
  Future<int> insertCheque(Cheque cheque);

  @insert
  Future<void> insertCheques(List<Cheque> cheques);

  @update
  Future<void> updateCheque(Cheque cheque);

  @Query('DELETE FROM cheques WHERE id = :id')
  Future<void> deleteChequeById(int id);

  @Query('SELECT * FROM accounts WHERE id = :accountId')
  Future<Account?> getAccountById(int accountId);

  @Query(
    'UPDATE accounts SET current_balance = :newBalance WHERE id = :accountId',
  )
  Future<void> updateAccountBalance(int accountId, int newBalance);

  @insert
  Future<int> insertAccountTransaction(AccountTransaction transaction);

  @Query('SELECT * FROM transactions WHERE id = :txId')
  Future<AccountTransaction?> getAccountTransactionById(int txId);

  @Query('DELETE FROM transactions WHERE id = :txId')
  Future<void> deleteAccountTransactionById(int txId);

  @Query('SELECT * FROM installments WHERE id = :id')
  Future<Installment?> getInstallmentById(int id);

  @Query('SELECT * FROM installments WHERE plan_id = :planId')
  Future<List<Installment>> getInstallmentsByPlan(int planId);

  @update
  Future<void> updateInstallment(Installment installment);

  @Query(
    'SELECT * FROM installment_payments WHERE installment_id = :installmentId',
  )
  Future<List<InstallmentPayment>> getPaymentsByInstallment(int installmentId);

  @insert
  Future<int> insertInstallmentPayment(InstallmentPayment payment);

  @Query(
    'DELETE FROM installment_payments WHERE linked_account_tx_id = :linkedTxId',
  )
  Future<void> deletePaymentsByLinkedTxId(int linkedTxId);

  @Query('SELECT * FROM installment_plans WHERE id = :planId')
  Future<InstallmentPlan?> getPlanById(int planId);

  @update
  Future<void> updatePlan(InstallmentPlan plan);

  @Query('SELECT * FROM bill_occurrences WHERE id = :id')
  Future<BillOccurrence?> getBillOccurrenceById(int id);

  @update
  Future<void> updateBillOccurrence(BillOccurrence occurrence);

  @Query(
    'SELECT * FROM installment_payments WHERE receipt_path = :receiptPath',
  )
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
    String receiptPath,
  );

  @Query('SELECT * FROM bill_occurrences WHERE receipt_path = :receiptPath')
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(String receiptPath);

  @Query('SELECT * FROM transactions WHERE receipt_path = :receiptPath')
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  );

  @Query('SELECT * FROM plan_attachments WHERE file_path = :filePath')
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath);

  @transaction
  Future<void> passChequeAtomic(
    int chequeId,
    int? accountId,
    int passDateEpoch,
    String? txNote,
    String? note,
    int createdAt,
  ) async {
    final existing = await getChequeById(chequeId);
    if (existing == null) {
      throw StateError('چک مورد نظر یافت نشد');
    }
    if (existing.status == 'PASSED') {
      throw StateError('این چک قبلاً پاس شده است');
    }
    if (existing.status == 'RETURNED') {
      throw StateError('چک مستردشده را ابتدا به حالت در انتظار بازگردانید');
    }

    final targetAccountId = accountId ?? existing.accountId;
    if (targetAccountId == null) {
      throw ArgumentError('برای پاس شدن چک باید حساب بانکی انتخاب شود');
    }
    final account = await getAccountById(targetAccountId);
    if (account == null || account.isArchived) {
      throw StateError('حساب بانکی انتخاب‌شده فعال نیست');
    }

    final isIssued = existing.type == 'ISSUED';
    final txId = await insertAccountTransaction(
      AccountTransaction(
        accountId: targetAccountId,
        type: isIssued ? 'CHEQUE_PASS_OUT' : 'CHEQUE_PASS_IN',
        amount: existing.amount,
        dateEpoch: passDateEpoch,
        note: txNote,
        receiptPath: existing.receiptPath,
      ),
    );

    final nextBalance = isIssued
        ? account.currentBalance - existing.amount
        : account.currentBalance + existing.amount;
    await updateAccountBalance(targetAccountId, nextBalance);

    if (isIssued && existing.installmentId != null) {
      final inst = await getInstallmentById(existing.installmentId!);
      if (inst != null) {
        final remaining = math.max(
          0,
          inst.amount - inst.paidAmount - inst.waivedAmount,
        );
        final payAmount = math.min(existing.amount, remaining);
        if (payAmount > 0) {
          await insertInstallmentPayment(
            InstallmentPayment(
              installmentId: inst.id!,
              amount: payAmount,
              paidDate: passDateEpoch,
              isEarlySettlement: false,
              trackingCode: existing.sayadiId,
              receiptPath: existing.receiptPath,
              linkedAccountTxId: txId,
              note: 'پرداخت با پاس شدن چک',
              createdAt: createdAt,
            ),
          );
          await _recalculateInstallmentPaidAmount(inst);
          await _refreshPlanCompletion(inst.planId);
        }
      }
    } else if (isIssued && existing.billOccurrenceId != null) {
      final occ = await getBillOccurrenceById(existing.billOccurrenceId!);
      if (occ != null && occ.status != 'PAID') {
        await updateBillOccurrence(
          BillOccurrence(
            id: occ.id,
            billId: occ.billId,
            periodKey: occ.periodKey,
            dueDate: occ.dueDate,
            expectedAmount: occ.expectedAmount,
            paidAmount: existing.amount,
            status: 'PAID',
            paidDate: passDateEpoch,
            trackingCode: existing.sayadiId,
            receiptPath: occ.receiptPath ?? existing.receiptPath,
            linkedAccountTxId: txId,
            note: occ.note ?? 'پرداخت با پاس شدن چک',
          ),
        );
      }
    }

    await updateCheque(
      Cheque(
        id: existing.id,
        type: existing.type,
        sayadiId: existing.sayadiId,
        amount: existing.amount,
        dueDate: existing.dueDate,
        bankName: existing.bankName,
        accountId: targetAccountId,
        personId: existing.personId,
        installmentId: existing.installmentId,
        billOccurrenceId: existing.billOccurrenceId,
        status: 'PASSED',
        isSayadRegistered: existing.isSayadRegistered,
        linkedAccountTxId: txId,
        receiptPath: existing.receiptPath,
        note: note ?? existing.note,
      ),
    );
  }

  @transaction
  Future<void> revertChequeToPendingAtomic(int chequeId) async {
    final existing = await getChequeById(chequeId);
    if (existing == null) {
      throw StateError('چک مورد نظر یافت نشد');
    }
    if (existing.status == 'PENDING') return;

    final txId = existing.linkedAccountTxId;
    if (existing.status == 'PASSED' && txId != null) {
      final tx = await getAccountTransactionById(txId);
      if (tx != null) {
        final account = await getAccountById(tx.accountId);
        if (account != null) {
          final revertedBalance = tx.type == 'CHEQUE_PASS_OUT'
              ? account.currentBalance + tx.amount
              : account.currentBalance - tx.amount;
          await updateAccountBalance(account.id!, revertedBalance);
        }
        await deleteAccountTransactionById(txId);
      }

      if (existing.installmentId != null) {
        await deletePaymentsByLinkedTxId(txId);
        final inst = await getInstallmentById(existing.installmentId!);
        if (inst != null) {
          await _recalculateInstallmentPaidAmount(inst);
          await _refreshPlanCompletion(inst.planId);
        }
      }

      if (existing.billOccurrenceId != null) {
        final occ = await getBillOccurrenceById(existing.billOccurrenceId!);
        if (occ != null && occ.linkedAccountTxId == txId) {
          await updateBillOccurrence(
            BillOccurrence(
              id: occ.id,
              billId: occ.billId,
              periodKey: occ.periodKey,
              dueDate: occ.dueDate,
              expectedAmount: occ.expectedAmount,
              paidAmount: 0,
              status: 'PENDING',
              paidDate: null,
              trackingCode: null,
              receiptPath: null,
              linkedAccountTxId: null,
              note: occ.note,
            ),
          );
        }
      }
    }

    await updateCheque(
      Cheque(
        id: existing.id,
        type: existing.type,
        sayadiId: existing.sayadiId,
        amount: existing.amount,
        dueDate: existing.dueDate,
        bankName: existing.bankName,
        accountId: existing.accountId,
        personId: existing.personId,
        installmentId: existing.installmentId,
        billOccurrenceId: existing.billOccurrenceId,
        status: 'PENDING',
        isSayadRegistered: existing.isSayadRegistered,
        linkedAccountTxId: null,
        receiptPath: existing.receiptPath,
        note: existing.note,
      ),
    );
  }

  @transaction
  Future<void> updateChequeStatusAtomic(
    int chequeId,
    String newStatus,
    String? note,
  ) async {
    final existing = await getChequeById(chequeId);
    if (existing == null) {
      throw StateError('چک مورد نظر یافت نشد');
    }
    if (existing.status == 'PASSED') {
      throw StateError('چک پاس‌شده را ابتدا بازگردانی کنید');
    }
    await updateCheque(
      Cheque(
        id: existing.id,
        type: existing.type,
        sayadiId: existing.sayadiId,
        amount: existing.amount,
        dueDate: existing.dueDate,
        bankName: existing.bankName,
        accountId: existing.accountId,
        personId: existing.personId,
        installmentId: existing.installmentId,
        billOccurrenceId: existing.billOccurrenceId,
        status: newStatus,
        isSayadRegistered: existing.isSayadRegistered,
        linkedAccountTxId: existing.linkedAccountTxId,
        receiptPath: existing.receiptPath,
        note: note ?? existing.note,
      ),
    );
  }

  @transaction
  Future<String> deleteChequeAndCollectReceiptAtomic(int chequeId) async {
    final existing = await getChequeById(chequeId);
    if (existing == null) return '';

    final path = existing.receiptPath;
    await deleteChequeById(chequeId);

    if (path == null || path.isEmpty) return '';
    final otherCheques = await getChequesByReceiptPath(path);
    final otherPayments = await getInstallmentPaymentsByReceiptPath(path);
    final otherOccs = await getOccurrencesByReceiptPath(path);
    final otherTxs = await getTransactionsByReceiptPath(path);
    final otherAttachments = await getAttachmentsByFilePath(path);
    if (otherCheques.isEmpty &&
        otherPayments.isEmpty &&
        otherOccs.isEmpty &&
        otherTxs.isEmpty &&
        otherAttachments.isEmpty) {
      return path;
    }
    return '';
  }

  Future<void> _recalculateInstallmentPaidAmount(Installment installment) async {
    final payments = await getPaymentsByInstallment(installment.id!);
    final totalPaid = payments.fold<int>(0, (sum, p) => sum + p.amount);
    await updateInstallment(
      Installment(
        id: installment.id,
        planId: installment.planId,
        installmentNumber: installment.installmentNumber,
        amount: installment.amount,
        paidAmount: totalPaid,
        waivedAmount: installment.waivedAmount,
        dueDate: installment.dueDate,
        chequeSayadiId: installment.chequeSayadiId,
        note: installment.note,
      ),
    );
  }

  Future<void> _refreshPlanCompletion(int planId) async {
    final plan = await getPlanById(planId);
    if (plan == null || plan.status == 'CANCELLED') return;
    final rows = await getInstallmentsByPlan(planId);
    final allSettled =
        rows.isNotEmpty &&
        rows.every((r) => (r.paidAmount + r.waivedAmount) >= r.amount);
    final nextStatus = allSettled ? 'COMPLETED' : 'ACTIVE';
    if (plan.isCompleted != allSettled || plan.status != nextStatus) {
      await updatePlan(
        InstallmentPlan(
          id: plan.id,
          category: plan.category,
          subType: plan.subType,
          paymentMethod: plan.paymentMethod,
          title: plan.title,
          providerName: plan.providerName,
          personId: plan.personId,
          principalAmount: plan.principalAmount,
          downPayment: plan.downPayment,
          upfrontFee: plan.upfrontFee,
          interestRate: plan.interestRate,
          disbursementDate: plan.disbursementDate,
          defaultAccountId: plan.defaultAccountId,
          loanTxId: plan.loanTxId,
          totalAmount: plan.totalAmount,
          totalCount: plan.totalCount,
          guaranteeType: plan.guaranteeType,
          guarantorName: plan.guarantorName,
          referenceCode: plan.referenceCode,
          intervalType: plan.intervalType,
          penaltyRate: plan.penaltyRate,
          reminderDaysJson: plan.reminderDaysJson,
          isCompleted: allSettled,
          status: nextStatus,
          note: plan.note,
          createdAt: plan.createdAt,
        ),
      );
    }
  }
}
