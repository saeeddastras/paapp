import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';

@dao
abstract class RecurringBillDao {
  @Query('SELECT * FROM recurring_bills ORDER BY is_active DESC, created_at DESC')
  Future<List<RecurringBill>> getAllBills();

  @Query('SELECT * FROM recurring_bills WHERE is_active = 1 ORDER BY id DESC')
  Future<List<RecurringBill>> getActiveBills();

  @Query('SELECT * FROM recurring_bills WHERE id = :billId')
  Future<RecurringBill?> getBillById(int billId);

  @insert
  Future<int> insertBill(RecurringBill bill);

  @update
  Future<void> updateBill(RecurringBill bill);

  @Query('DELETE FROM recurring_bills WHERE id = :billId')
  Future<void> deleteBillById(int billId);

  @Query('SELECT * FROM bill_occurrences ORDER BY due_date DESC, id DESC')
  Future<List<BillOccurrence>> getAllOccurrences();

  @Query(
    'SELECT * FROM bill_occurrences WHERE bill_id = :billId ORDER BY due_date DESC, id DESC',
  )
  Future<List<BillOccurrence>> getOccurrencesByBill(int billId);

  @Query('SELECT * FROM bill_occurrences WHERE id = :id')
  Future<BillOccurrence?> getOccurrenceById(int id);

  @Query(
    "SELECT * FROM bill_occurrences WHERE status = 'PENDING' AND due_date <= :maxDueEpoch ORDER BY due_date ASC",
  )
  Future<List<BillOccurrence>> getPendingOccurrencesUpTo(int maxDueEpoch);

  @Query(
    'SELECT * FROM bill_occurrences WHERE receipt_path = :receiptPath',
  )
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(String receiptPath);

  @Insert(onConflict: OnConflictStrategy.ignore)
  Future<int> insertOccurrenceIgnore(BillOccurrence occurrence);

  @Insert(onConflict: OnConflictStrategy.ignore)
  Future<void> insertOccurrencesIgnore(List<BillOccurrence> occurrences);

  @update
  Future<void> updateOccurrence(BillOccurrence occurrence);

  @update
  Future<void> updateOccurrences(List<BillOccurrence> occurrences);

  @Query("SELECT * FROM categories WHERE type = 'EXPENSE' ORDER BY id ASC")
  Future<List<Category>> getExpenseCategories();

  @insert
  Future<int> insertCategory(Category category);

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

  @Query(
    'SELECT * FROM installment_payments WHERE receipt_path = :receiptPath',
  )
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
    String receiptPath,
  );

  @Query(
    'SELECT * FROM transactions WHERE receipt_path = :receiptPath',
  )
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  );

  @Query('SELECT * FROM plan_attachments WHERE bill_id = :billId ORDER BY created_at DESC, id DESC')
  Future<List<PlanAttachment>> getAttachmentsByBill(int billId);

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

  @transaction
  Future<void> updateBillAndPendingOccurrencesAtomic(
    RecurringBill updatedBill,
  ) async {
    await updateBill(updatedBill);
    final billId = updatedBill.id;
    if (billId == null) return;
    final occurrences = await getOccurrencesByBill(billId);
    final pendingToUpdate = <BillOccurrence>[];
    for (final occ in occurrences) {
      if (occ.status == 'PENDING' && occ.expectedAmount != updatedBill.defaultAmount) {
        pendingToUpdate.add(
          BillOccurrence(
            id: occ.id,
            billId: occ.billId,
            periodKey: occ.periodKey,
            dueDate: occ.dueDate,
            expectedAmount: updatedBill.defaultAmount,
            paidAmount: occ.paidAmount,
            status: occ.status,
            paidDate: occ.paidDate,
            trackingCode: occ.trackingCode,
            receiptPath: occ.receiptPath,
            linkedAccountTxId: occ.linkedAccountTxId,
            note: occ.note,
          ),
        );
      }
    }
    if (pendingToUpdate.isNotEmpty) {
      await updateOccurrences(pendingToUpdate);
    }
  }

  @transaction
  Future<void> payOccurrenceAtomic(
    int occurrenceId,
    int paidAmount,
    int paidDate,
    int? accountId,
    String? txNote,
    int? categoryId,
    String? trackingCode,
    String? receiptPath,
    String? note,
  ) async {
    final existing = await getOccurrenceById(occurrenceId);
    if (existing == null) {
      throw StateError('دوره مورد نظر یافت نشد');
    }
    if (existing.status == 'PAID') {
      throw StateError('این دوره قبلاً پرداخت شده است');
    }
    if (paidAmount <= 0) {
      throw ArgumentError('مبلغ پرداخت باید مثبت باشد');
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
          categoryId: categoryId,
          type: 'EXPENSE',
          amount: paidAmount,
          dateEpoch: paidDate,
          note: txNote,
          receiptPath: receiptPath,
        ),
      );
      await updateAccountBalance(accountId, account.currentBalance - paidAmount);
    }

    await updateOccurrence(
      BillOccurrence(
        id: existing.id,
        billId: existing.billId,
        periodKey: existing.periodKey,
        dueDate: existing.dueDate,
        expectedAmount: existing.expectedAmount,
        paidAmount: paidAmount,
        status: 'PAID',
        paidDate: paidDate,
        trackingCode: trackingCode,
        receiptPath: receiptPath,
        linkedAccountTxId: linkedTxId,
        note: note,
      ),
    );
  }

  @transaction
  Future<String> rollbackOccurrencePaymentAtomic(int occurrenceId) async {
    final existing = await getOccurrenceById(occurrenceId);
    if (existing == null || existing.status != 'PAID') return '';

    if (existing.linkedAccountTxId != null) {
      final tx = await getAccountTransactionById(existing.linkedAccountTxId!);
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

    await updateOccurrence(
      BillOccurrence(
        id: existing.id,
        billId: existing.billId,
        periodKey: existing.periodKey,
        dueDate: existing.dueDate,
        expectedAmount: existing.expectedAmount,
        paidAmount: 0,
        status: 'PENDING',
        paidDate: null,
        trackingCode: null,
        receiptPath: null,
        linkedAccountTxId: null,
        note: existing.note,
      ),
    );

    return existing.receiptPath ?? '';
  }

  @transaction
  Future<void> skipOccurrenceAtomic(int occurrenceId, String? note) async {
    final existing = await getOccurrenceById(occurrenceId);
    if (existing == null) {
      throw StateError('دوره مورد نظر یافت نشد');
    }
    if (existing.status == 'PAID') {
      throw StateError('دوره پرداخت‌شده را نمی‌توان رد کرد؛ ابتدا پرداخت را لغو کنید');
    }
    await updateOccurrence(
      BillOccurrence(
        id: existing.id,
        billId: existing.billId,
        periodKey: existing.periodKey,
        dueDate: existing.dueDate,
        expectedAmount: existing.expectedAmount,
        paidAmount: 0,
        status: 'SKIPPED',
        paidDate: null,
        trackingCode: null,
        receiptPath: null,
        linkedAccountTxId: null,
        note: note ?? existing.note,
      ),
    );
  }

  @transaction
  Future<void> unskipOccurrenceAtomic(int occurrenceId) async {
    final existing = await getOccurrenceById(occurrenceId);
    if (existing == null) {
      throw StateError('دوره مورد نظر یافت نشد');
    }
    if (existing.status != 'SKIPPED') return;
    await updateOccurrence(
      BillOccurrence(
        id: existing.id,
        billId: existing.billId,
        periodKey: existing.periodKey,
        dueDate: existing.dueDate,
        expectedAmount: existing.expectedAmount,
        paidAmount: 0,
        status: 'PENDING',
        paidDate: null,
        trackingCode: null,
        receiptPath: null,
        linkedAccountTxId: null,
        note: existing.note,
      ),
    );
  }

  @transaction
  Future<void> updateOccurrenceAmountAtomic(
    int occurrenceId,
    int newExpectedAmount,
    String? note,
  ) async {
    final existing = await getOccurrenceById(occurrenceId);
    if (existing == null) {
      throw StateError('دوره مورد نظر یافت نشد');
    }
    if (existing.status == 'PAID') {
      throw StateError('مبلغ دوره پرداخت‌شده قابل تغییر نیست');
    }
    if (newExpectedAmount <= 0) {
      throw ArgumentError('مبلغ دوره باید مثبت باشد');
    }
    await updateOccurrence(
      BillOccurrence(
        id: existing.id,
        billId: existing.billId,
        periodKey: existing.periodKey,
        dueDate: existing.dueDate,
        expectedAmount: newExpectedAmount,
        paidAmount: existing.paidAmount,
        status: existing.status,
        paidDate: existing.paidDate,
        trackingCode: existing.trackingCode,
        receiptPath: existing.receiptPath,
        linkedAccountTxId: existing.linkedAccountTxId,
        note: note ?? existing.note,
      ),
    );
  }

  @transaction
  Future<int> renewBillAtomic(int oldBillId, RecurringBill newBill) async {
    final oldBill = await getBillById(oldBillId);
    if (oldBill != null && oldBill.isActive) {
      await updateBill(
        RecurringBill(
          id: oldBill.id,
          title: oldBill.title,
          billKind: oldBill.billKind,
          billIdentifier: oldBill.billIdentifier,
          categoryId: oldBill.categoryId,
          defaultAmount: oldBill.defaultAmount,
          isVariableAmount: oldBill.isVariableAmount,
          billingCycle: oldBill.billingCycle,
          dueDayOfMonth: oldBill.dueDayOfMonth,
          paymentMethod: oldBill.paymentMethod,
          activeMonthsMask: oldBill.activeMonthsMask,
          personId: oldBill.personId,
          defaultAccountId: oldBill.defaultAccountId,
          reminderDaysJson: oldBill.reminderDaysJson,
          renewalReminderDays: oldBill.renewalReminderDays,
          startDate: oldBill.startDate,
          endDate: oldBill.endDate,
          isActive: false,
          note: oldBill.note,
          createdAt: oldBill.createdAt,
        ),
      );
    }
    return insertBill(newBill);
  }

  @transaction
  Future<List<String>> deleteBillAndCollectReceiptsAtomic(int billId) async {
    final occurrences = await getOccurrencesByBill(billId);
    final attachments = await getAttachmentsByBill(billId);
    final candidateReceipts = <String>{
      ...occurrences
          .map((o) => o.receiptPath)
          .whereType<String>()
          .where((p) => p.isNotEmpty),
      ...attachments
          .map((a) => a.filePath)
          .where((p) => p.isNotEmpty),
    };

    await deleteBillById(billId);

    final orphanReceipts = <String>[];
    for (final path in candidateReceipts) {
      final otherOccs = await getOccurrencesByReceiptPath(path);
      final otherInstallmentPayments =
          await getInstallmentPaymentsByReceiptPath(path);
      final otherTxs = await getTransactionsByReceiptPath(path);
      final otherAttachments = await getAttachmentsByFilePath(path);
      final otherCheques = await getChequesByReceiptPath(path);
      if (otherOccs.isEmpty &&
          otherInstallmentPayments.isEmpty &&
          otherTxs.isEmpty &&
          otherAttachments.isEmpty &&
          otherCheques.isEmpty) {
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
    final otherOccs = await getOccurrencesByReceiptPath(path);
    final otherInstallmentPayments =
        await getInstallmentPaymentsByReceiptPath(path);
    final otherTxs = await getTransactionsByReceiptPath(path);
    final otherCheques = await getChequesByReceiptPath(path);
    if (otherAttachments.isEmpty &&
        otherOccs.isEmpty &&
        otherInstallmentPayments.isEmpty &&
        otherTxs.isEmpty &&
        otherCheques.isEmpty) {
      return path;
    }
    return '';
  }
}
