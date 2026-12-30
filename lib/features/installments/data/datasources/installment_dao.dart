import 'dart:math' as math;

import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';

@dao
abstract class InstallmentDao {
  @Query(
    "SELECT * FROM installment_plans ORDER BY CASE WHEN status = 'CANCELLED' THEN 2 WHEN is_completed = 1 THEN 1 ELSE 0 END ASC, created_at DESC",
  )
  Future<List<InstallmentPlan>> getAllPlans();

  @Query('SELECT * FROM installment_plans WHERE id = :planId')
  Future<InstallmentPlan?> getPlanById(int planId);

  @insert
  Future<int> insertPlan(InstallmentPlan plan);

  @update
  Future<void> updatePlan(InstallmentPlan plan);

  @Query('DELETE FROM installment_plans WHERE id = :planId')
  Future<void> deletePlanById(int planId);

  @Query('SELECT * FROM plan_guarantees ORDER BY id ASC')
  Future<List<PlanGuarantee>> getAllGuarantees();

  @Query('SELECT * FROM plan_guarantees WHERE plan_id = :planId ORDER BY id ASC')
  Future<List<PlanGuarantee>> getGuaranteesByPlan(int planId);

  @insert
  Future<void> insertGuarantees(List<PlanGuarantee> guarantees);

  @Query('DELETE FROM plan_guarantees WHERE plan_id = :planId')
  Future<void> deleteGuaranteesByPlan(int planId);

  @Query('SELECT * FROM plan_attachments WHERE plan_id = :planId ORDER BY created_at DESC, id DESC')
  Future<List<PlanAttachment>> getAttachmentsByPlan(int planId);

  @Query('SELECT * FROM plan_attachments WHERE id = :id')
  Future<PlanAttachment?> getAttachmentById(int id);

  @Query('SELECT * FROM plan_attachments WHERE file_path = :filePath')
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath);

  @insert
  Future<int> insertAttachment(PlanAttachment attachment);

  @Query('DELETE FROM plan_attachments WHERE id = :id')
  Future<void> deleteAttachmentById(int id);

  @Query('SELECT * FROM cheques WHERE receipt_path = :receiptPath')
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath);

  @Query('SELECT * FROM cheques WHERE installment_id = :installmentId')
  Future<List<Cheque>> getChequesByInstallment(int installmentId);

  @insert
  Future<int> insertCheque(Cheque cheque);

  @update
  Future<void> updateCheque(Cheque cheque);

  @Query('SELECT * FROM bill_occurrences WHERE receipt_path = :receiptPath')
  Future<List<BillOccurrence>> getBillOccurrencesByReceiptPath(String receiptPath);

  @Query('SELECT * FROM installments ORDER BY due_date ASC')
  Future<List<Installment>> getAllInstallments();

  @Query(
    'SELECT * FROM installments WHERE plan_id = :planId ORDER BY installment_number ASC',
  )
  Future<List<Installment>> getInstallmentsByPlan(int planId);

  @Query('SELECT * FROM installments WHERE id = :id')
  Future<Installment?> getInstallmentById(int id);

  @Query(
    'SELECT * FROM installments WHERE (paid_amount + waived_amount) < amount ORDER BY due_date ASC',
  )
  Future<List<Installment>> getUnpaidInstallments();

  @Query(
    'SELECT * FROM installments WHERE (paid_amount + waived_amount) < amount AND due_date < :nowEpoch ORDER BY due_date ASC',
  )
  Future<List<Installment>> getOverdueInstallments(int nowEpoch);

  @insert
  Future<int> insertInstallment(Installment installment);

  @insert
  Future<void> insertInstallments(List<Installment> installments);

  @update
  Future<void> updateInstallment(Installment installment);

  @update
  Future<void> updateInstallments(List<Installment> installments);

  @Query(
    'SELECT * FROM installment_payments WHERE installment_id = :installmentId ORDER BY paid_date DESC, id DESC',
  )
  Future<List<InstallmentPayment>> getPaymentsByInstallment(int installmentId);

  @Query(
    'SELECT p.* FROM installment_payments p INNER JOIN installments i ON p.installment_id = i.id WHERE i.plan_id = :planId ORDER BY p.paid_date DESC, p.id DESC',
  )
  Future<List<InstallmentPayment>> getPaymentsByPlan(int planId);

  @Query('SELECT * FROM installment_payments WHERE id = :paymentId')
  Future<InstallmentPayment?> getPaymentById(int paymentId);

  @Query(
    'SELECT p.* FROM installment_payments p INNER JOIN installments i ON p.installment_id = i.id WHERE i.plan_id = :planId AND p.is_early_settlement = 1',
  )
  Future<List<InstallmentPayment>> getEarlySettlementPaymentsByPlan(int planId);

  @Query(
    'SELECT * FROM installment_payments WHERE receipt_path = :receiptPath',
  )
  Future<List<InstallmentPayment>> getPaymentsByReceiptPath(String receiptPath);

  @Query(
    'SELECT * FROM transactions WHERE receipt_path = :receiptPath',
  )
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  );

  @insert
  Future<int> insertPayment(InstallmentPayment payment);

  @Query('DELETE FROM installment_payments WHERE id = :paymentId')
  Future<void> deletePaymentById(int paymentId);

  @Query(
    'DELETE FROM installment_payments WHERE is_early_settlement = 1 AND installment_id IN (SELECT id FROM installments WHERE plan_id = :planId)',
  )
  Future<void> deleteEarlySettlementPaymentsByPlan(int planId);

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

  @transaction
  Future<int> createPlanWithInstallments(
    InstallmentPlan plan,
    List<Installment> Function(int planId) buildRows,
    int createdAt,
    String initialPaymentNote,
    List<PlanGuarantee> Function(int planId)? buildGuarantees,
    int? depositLoanToAccountId,
    String? loanTxNote,
    bool autoCreateCheques,
    bool isSayadRegistered,
    int? chequeAccountId,
  ) async {
    int? loanTxId;
    final principal = plan.principalAmount ?? 0;
    if (depositLoanToAccountId != null && principal > 0) {
      final account = await getAccountById(depositLoanToAccountId);
      if (account == null || account.isArchived) {
        throw StateError('حساب بانکی انتخاب‌شده فعال نیست');
      }
      loanTxId = await insertAccountTransaction(
        AccountTransaction(
          accountId: depositLoanToAccountId,
          type: 'LOAN_RECEIVED',
          amount: principal,
          dateEpoch: plan.disbursementDate ?? createdAt,
          note: loanTxNote,
        ),
      );
      await updateAccountBalance(
        depositLoanToAccountId,
        account.currentBalance + principal,
      );
    }

    final planToInsert =
        loanTxId != null ? _clonePlan(plan, loanTxId: loanTxId) : plan;
    final planId = await insertPlan(planToInsert);
    if (buildGuarantees != null) {
      final guarantees = buildGuarantees(planId);
      if (guarantees.isNotEmpty) {
        await insertGuarantees(guarantees);
      }
    }
    final rows = buildRows(planId);
    for (final row in rows) {
      final installmentId = await insertInstallment(row);
      if (row.paidAmount > 0) {
        await insertPayment(
          InstallmentPayment(
            installmentId: installmentId,
            amount: row.paidAmount,
            paidDate: row.dueDate,
            isEarlySettlement: false,
            linkedAccountTxId: null,
            note: initialPaymentNote,
            createdAt: createdAt,
          ),
        );
      }
      if (autoCreateCheques && row.paidAmount < row.amount) {
        await insertCheque(
          Cheque(
            type: 'ISSUED',
            sayadiId: row.chequeSayadiId,
            amount: row.amount - row.paidAmount,
            dueDate: row.dueDate,
            bankName: plan.providerName,
            accountId: chequeAccountId,
            personId: plan.personId,
            installmentId: installmentId,
            status: 'PENDING',
            isSayadRegistered: isSayadRegistered,
            note: '${plan.title} • قسط ${row.installmentNumber}',
          ),
        );
      }
    }
    return planId;
  }

  @transaction
  Future<void> updatePlanMetadataAtomic(
    InstallmentPlan updatedPlan,
    List<PlanGuarantee> guarantees,
    Map<int, int> updatedDueDatesByInstallmentId,
  ) async {
    await updatePlan(updatedPlan);
    final planId = updatedPlan.id;
    if (planId != null) {
      await deleteGuaranteesByPlan(planId);
      if (guarantees.isNotEmpty) {
        await insertGuarantees(guarantees);
      }
      if (updatedDueDatesByInstallmentId.isNotEmpty) {
        final rows = await getInstallmentsByPlan(planId);
        final toUpdate = <Installment>[];
        for (final row in rows) {
          final id = row.id;
          if (id == null || !updatedDueDatesByInstallmentId.containsKey(id)) {
            continue;
          }
          // Safety invariant: never shift already-settled installments.
          if ((row.paidAmount + row.waivedAmount) >= row.amount) {
            continue;
          }
          final nextDueDate = updatedDueDatesByInstallmentId[id]!;
          if (row.dueDate != nextDueDate) {
            toUpdate.add(
              Installment(
                id: row.id,
                planId: row.planId,
                installmentNumber: row.installmentNumber,
                amount: row.amount,
                paidAmount: row.paidAmount,
                waivedAmount: row.waivedAmount,
                dueDate: nextDueDate,
                chequeSayadiId: row.chequeSayadiId,
                note: row.note,
              ),
            );
          }
          final linkedCheques = await getChequesByInstallment(id);
          for (final ch in linkedCheques) {
            if (ch.status == 'PENDING' && ch.dueDate != nextDueDate) {
              await updateCheque(
                Cheque(
                  id: ch.id,
                  type: ch.type,
                  sayadiId: ch.sayadiId,
                  amount: ch.amount,
                  dueDate: nextDueDate,
                  bankName: ch.bankName,
                  accountId: ch.accountId,
                  personId: ch.personId,
                  installmentId: ch.installmentId,
                  billOccurrenceId: ch.billOccurrenceId,
                  status: ch.status,
                  isSayadRegistered: ch.isSayadRegistered,
                  linkedAccountTxId: ch.linkedAccountTxId,
                  receiptPath: ch.receiptPath,
                  note: ch.note,
                ),
              );
            }
          }
        }
        if (toUpdate.isNotEmpty) {
          await updateInstallments(toUpdate);
        }
      }
      await _refreshPlanCompletion(planId);
    }
  }

  @transaction
  Future<void> batchUpdateSayadiIdsAtomic(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  ) async {
    final rows = await getInstallmentsByPlan(planId);
    final toUpdate = <Installment>[];
    for (final row in rows) {
      final id = row.id;
      if (id == null || !sayadiByInstallmentId.containsKey(id)) continue;
      final nextSayadi = sayadiByInstallmentId[id];
      if (row.chequeSayadiId != nextSayadi) {
        toUpdate.add(
          Installment(
            id: row.id,
            planId: row.planId,
            installmentNumber: row.installmentNumber,
            amount: row.amount,
            paidAmount: row.paidAmount,
            waivedAmount: row.waivedAmount,
            dueDate: row.dueDate,
            chequeSayadiId: nextSayadi,
            note: row.note,
          ),
        );
      }
      final linkedCheques = await getChequesByInstallment(id);
      for (final ch in linkedCheques) {
        if (ch.sayadiId != nextSayadi) {
          await updateCheque(
            Cheque(
              id: ch.id,
              type: ch.type,
              sayadiId: nextSayadi,
              amount: ch.amount,
              dueDate: ch.dueDate,
              bankName: ch.bankName,
              accountId: ch.accountId,
              personId: ch.personId,
              installmentId: ch.installmentId,
              billOccurrenceId: ch.billOccurrenceId,
              status: ch.status,
              isSayadRegistered: ch.isSayadRegistered,
              linkedAccountTxId: ch.linkedAccountTxId,
              receiptPath: ch.receiptPath,
              note: ch.note,
            ),
          );
        }
      }
    }
    if (toUpdate.isNotEmpty) {
      await updateInstallments(toUpdate);
    }
  }

  @transaction
  Future<void> setPlanCancelledAtomic(int planId, bool cancelled) async {
    final plan = await getPlanById(planId);
    if (plan == null) {
      throw StateError('طرح قسطی یافت نشد');
    }
    final rows = await getInstallmentsByPlan(planId);
    final allSettled =
        rows.isNotEmpty &&
        rows.every((r) => (r.paidAmount + r.waivedAmount) >= r.amount);
    final nextStatus = cancelled
        ? 'CANCELLED'
        : (allSettled ? 'COMPLETED' : 'ACTIVE');
    await updatePlan(
      _clonePlan(
        plan,
        isCompleted: !cancelled && allSettled,
        status: nextStatus,
      ),
    );
  }

  @transaction
  Future<void> updatePlanAndRefreshCompletion(InstallmentPlan plan) async {
    await updatePlan(plan);
    if (plan.id != null) {
      await _refreshPlanCompletion(plan.id!);
    }
  }

  @transaction
  Future<int> payInstallmentAtomic(
    int installmentId,
    int amount,
    int paidDate,
    int? accountId,
    String? txNote,
    String? trackingCode,
    String? receiptPath,
    String? note,
    int createdAt,
  ) async {
    final existing = await getInstallmentById(installmentId);
    if (existing == null) {
      throw StateError('قسط مورد نظر یافت نشد');
    }
    final remaining = math.max(
      0,
      existing.amount - existing.paidAmount - existing.waivedAmount,
    );
    if (amount <= 0 || amount > remaining) {
      throw ArgumentError('مبلغ پرداخت از مانده قسط بیشتر یا نامعتبر است');
    }

    int? linkedTxId;
    if (accountId != null) {
      final account = await getAccountById(accountId);
      if (account == null || account.isArchived) {
        throw StateError('حساب بانکی انتخاب‌شده فعال نیست');
      }
      linkedTxId = await insertAccountTransaction(
        AccountTransaction(
          accountId: accountId,
          type: 'INSTALLMENT_PAYMENT',
          amount: amount,
          dateEpoch: paidDate,
          note: txNote,
          receiptPath: receiptPath,
        ),
      );
      await updateAccountBalance(accountId, account.currentBalance - amount);
    }

    final paymentId = await insertPayment(
      InstallmentPayment(
        installmentId: installmentId,
        amount: amount,
        paidDate: paidDate,
        isEarlySettlement: false,
        trackingCode: trackingCode,
        receiptPath: receiptPath,
        linkedAccountTxId: linkedTxId,
        note: note,
        createdAt: createdAt,
      ),
    );

    await _recalculateInstallmentPaidAmount(existing);
    await _refreshPlanCompletion(existing.planId);
    return paymentId;
  }

  @transaction
  Future<String> rollbackPaymentAtomic(int paymentId) async {
    final payment = await getPaymentById(paymentId);
    if (payment == null) return '';

    final installment = await getInstallmentById(payment.installmentId);

    if (payment.linkedAccountTxId != null) {
      final tx = await getAccountTransactionById(payment.linkedAccountTxId!);
      if (tx != null) {
        final account = await getAccountById(tx.accountId);
        if (account != null) {
          await updateAccountBalance(
            account.id!,
            account.currentBalance + tx.amount,
          );
        }
        await deleteAccountTransactionById(tx.id!);
      }
    }

    await deletePaymentById(paymentId);

    if (installment != null) {
      await _recalculateInstallmentPaidAmount(installment);
      await _refreshPlanCompletion(installment.planId);
    }

    return payment.receiptPath ?? '';
  }

  @transaction
  Future<void> earlySettlePlanAtomic(
    int planId,
    int discountAmount,
    int paidDate,
    int? accountId,
    String? txNote,
    String? trackingCode,
    String? note,
    int createdAt,
  ) async {
    final plan = await getPlanById(planId);
    if (plan == null) {
      throw StateError('طرح قسطی یافت نشد');
    }

    final allRows = await getInstallmentsByPlan(planId);
    final openRows = allRows
        .where((i) => (i.amount - i.paidAmount - i.waivedAmount) > 0)
        .toList();
    if (openRows.isEmpty) {
      throw StateError('تمام اقساط این طرح از قبل تسویه شده‌اند');
    }

    final totalRemaining = openRows.fold<int>(
      0,
      (sum, i) => sum + (i.amount - i.paidAmount - i.waivedAmount),
    );
    if (discountAmount < 0 || discountAmount > totalRemaining) {
      throw ArgumentError('مبلغ تخفیف نمی‌تواند از مانده کل بیشتر باشد');
    }

    final payableAmount = totalRemaining - discountAmount;
    int? linkedTxId;
    if (accountId != null && payableAmount > 0) {
      final account = await getAccountById(accountId);
      if (account == null || account.isArchived) {
        throw StateError('حساب بانکی انتخاب‌شده فعال نیست');
      }
      linkedTxId = await insertAccountTransaction(
        AccountTransaction(
          accountId: accountId,
          type: 'INSTALLMENT_PAYMENT',
          amount: payableAmount,
          dateEpoch: paidDate,
          note: txNote,
        ),
      );
      await updateAccountBalance(
        accountId,
        account.currentBalance - payableAmount,
      );
    }

    var remainingDiscount = discountAmount;
    for (final row in openRows.reversed) {
      final instRemaining = math.max(
        0,
        row.amount - row.paidAmount - row.waivedAmount,
      );
      final waiveForThis = math.min(remainingDiscount, instRemaining);
      remainingDiscount -= waiveForThis;
      final payForThis = instRemaining - waiveForThis;

      if (payForThis > 0) {
        await insertPayment(
          InstallmentPayment(
            installmentId: row.id!,
            amount: payForThis,
            paidDate: paidDate,
            isEarlySettlement: true,
            trackingCode: trackingCode,
            linkedAccountTxId: linkedTxId,
            note: note,
            createdAt: createdAt,
          ),
        );
      }

      await updateInstallment(
        Installment(
          id: row.id,
          planId: row.planId,
          installmentNumber: row.installmentNumber,
          amount: row.amount,
          paidAmount: row.paidAmount + payForThis,
          waivedAmount: row.waivedAmount + waiveForThis,
          dueDate: row.dueDate,
          chequeSayadiId: row.chequeSayadiId,
          note: row.note,
        ),
      );
    }

    await updatePlan(
      _clonePlan(plan, isCompleted: true, status: 'COMPLETED'),
    );
  }

  @transaction
  Future<void> undoEarlySettlementAtomic(int planId) async {
    final earlyPayments = await getEarlySettlementPaymentsByPlan(planId);
    final linkedTxIds = earlyPayments
        .map((e) => e.linkedAccountTxId)
        .whereType<int>()
        .toSet();

    for (final txId in linkedTxIds) {
      final tx = await getAccountTransactionById(txId);
      if (tx != null) {
        final account = await getAccountById(tx.accountId);
        if (account != null) {
          await updateAccountBalance(
            account.id!,
            account.currentBalance + tx.amount,
          );
        }
        await deleteAccountTransactionById(txId);
      }
    }

    await deleteEarlySettlementPaymentsByPlan(planId);

    final allRows = await getInstallmentsByPlan(planId);
    for (final row in allRows) {
      final payments = await getPaymentsByInstallment(row.id!);
      final totalPaid = payments.fold<int>(0, (sum, p) => sum + p.amount);
      await updateInstallment(
        Installment(
          id: row.id,
          planId: row.planId,
          installmentNumber: row.installmentNumber,
          amount: row.amount,
          paidAmount: totalPaid,
          waivedAmount: 0,
          dueDate: row.dueDate,
          chequeSayadiId: row.chequeSayadiId,
          note: row.note,
        ),
      );
    }

    await _refreshPlanCompletion(planId);
  }

  @transaction
  Future<void> updateInstallmentAmountAtomic(
    int installmentId,
    int newAmount,
    bool applyToFollowingUnpaid,
    String? chequeSayadiId,
    String? note,
  ) async {
    final target = await getInstallmentById(installmentId);
    if (target == null) {
      throw StateError('قسط مورد نظر یافت نشد');
    }
    if (newAmount <= 0) {
      throw ArgumentError('مبلغ قسط باید مثبت باشد');
    }

    final allRows = await getInstallmentsByPlan(target.planId);
    final rowsToUpdate = <Installment>[];

    for (final row in allRows) {
      final isTarget = row.id == target.id;
      final isFollowingUnpaid =
          applyToFollowingUnpaid &&
          row.installmentNumber >= target.installmentNumber &&
          (row.paidAmount + row.waivedAmount) < row.amount;

      if (isTarget || isFollowingUnpaid) {
        if (newAmount < (row.paidAmount + row.waivedAmount)) {
          throw ArgumentError(
            'مبلغ جدید قسط شماره ${row.installmentNumber} نمی‌تواند کمتر از مبلغ پرداخت‌شده باشد',
          );
        }
        rowsToUpdate.add(
          Installment(
            id: row.id,
            planId: row.planId,
            installmentNumber: row.installmentNumber,
            amount: newAmount,
            paidAmount: row.paidAmount,
            waivedAmount: row.waivedAmount,
            dueDate: row.dueDate,
            chequeSayadiId: isTarget ? chequeSayadiId : row.chequeSayadiId,
            note: isTarget ? note : row.note,
          ),
        );
      }
    }

    if (rowsToUpdate.isNotEmpty) {
      await updateInstallments(rowsToUpdate);
    }

    final updatedRows = await getInstallmentsByPlan(target.planId);
    final newTotalAmount = updatedRows.fold<int>(0, (sum, r) => sum + r.amount);
    final plan = await getPlanById(target.planId);
    if (plan != null) {
      final allSettled = updatedRows.every(
        (r) => (r.paidAmount + r.waivedAmount) >= r.amount,
      );
      final nextStatus = plan.status == 'CANCELLED'
          ? 'CANCELLED'
          : (allSettled ? 'COMPLETED' : 'ACTIVE');
      await updatePlan(
        _clonePlan(
          plan,
          totalAmount: newTotalAmount,
          isCompleted: allSettled,
          status: nextStatus,
        ),
      );
    }
  }

  @transaction
  Future<List<String>> deletePlanAndCollectReceiptsAtomic(int planId) async {
    final payments = await getPaymentsByPlan(planId);
    final attachments = await getAttachmentsByPlan(planId);
    final candidateReceipts = <String>{
      ...payments
          .map((p) => p.receiptPath)
          .whereType<String>()
          .where((p) => p.isNotEmpty),
      ...attachments
          .map((a) => a.filePath)
          .where((p) => p.isNotEmpty),
    };

    await deletePlanById(planId);

    final orphanReceipts = <String>[];
    for (final path in candidateReceipts) {
      final otherPayments = await getPaymentsByReceiptPath(path);
      final otherTxs = await getTransactionsByReceiptPath(path);
      final otherAttachments = await getAttachmentsByFilePath(path);
      final otherCheques = await getChequesByReceiptPath(path);
      final otherBillOccs = await getBillOccurrencesByReceiptPath(path);
      if (otherPayments.isEmpty &&
          otherTxs.isEmpty &&
          otherAttachments.isEmpty &&
          otherCheques.isEmpty &&
          otherBillOccs.isEmpty) {
        orphanReceipts.add(path);
      }
    }
    return orphanReceipts;
  }

  @transaction
  Future<String> deleteAttachmentAndCollectOrphanAtomic(int attachmentId) async {
    final existing = await getAttachmentById(attachmentId);
    if (existing == null) return '';
    final path = existing.filePath;
    await deleteAttachmentById(attachmentId);
    if (path.isEmpty) return '';

    final otherAttachments = await getAttachmentsByFilePath(path);
    final otherPayments = await getPaymentsByReceiptPath(path);
    final otherTxs = await getTransactionsByReceiptPath(path);
    final otherCheques = await getChequesByReceiptPath(path);
    final otherBillOccs = await getBillOccurrencesByReceiptPath(path);
    if (otherAttachments.isEmpty &&
        otherPayments.isEmpty &&
        otherTxs.isEmpty &&
        otherCheques.isEmpty &&
        otherBillOccs.isEmpty) {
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
    if (plan == null) return;
    if (plan.status == 'CANCELLED') return;
    final rows = await getInstallmentsByPlan(planId);
    final allSettled =
        rows.isNotEmpty &&
        rows.every((r) => (r.paidAmount + r.waivedAmount) >= r.amount);
    final nextStatus = allSettled ? 'COMPLETED' : 'ACTIVE';
    if (plan.isCompleted != allSettled || plan.status != nextStatus) {
      await updatePlan(
        _clonePlan(plan, isCompleted: allSettled, status: nextStatus),
      );
    }
  }

  InstallmentPlan _clonePlan(
    InstallmentPlan plan, {
    int? totalAmount,
    bool? isCompleted,
    String? status,
    int? loanTxId,
  }) {
    return InstallmentPlan(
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
      loanTxId: loanTxId ?? plan.loanTxId,
      totalAmount: totalAmount ?? plan.totalAmount,
      totalCount: plan.totalCount,
      guaranteeType: plan.guaranteeType,
      guarantorName: plan.guarantorName,
      referenceCode: plan.referenceCode,
      intervalType: plan.intervalType,
      penaltyRate: plan.penaltyRate,
      reminderDaysJson: plan.reminderDaysJson,
      isCompleted: isCompleted ?? plan.isCompleted,
      status: status ?? plan.status,
      note: plan.note,
      createdAt: plan.createdAt,
    );
  }
}
