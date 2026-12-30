import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';
import 'package:paapp/features/persons/data/models/person_entry_item.dart';
import 'package:paapp/features/persons/data/models/settlement_checkpoint.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';

@dao
abstract class PersonDao {
  @Query('SELECT * FROM persons ORDER BY created_at DESC')
  Future<List<Person>> getAllPersons();

  @Query('SELECT * FROM persons WHERE id = :id')
  Future<Person?> getPersonById(int id);

  @insert
  Future<int> insertPerson(Person person);

  @update
  Future<void> updatePerson(Person person);

  @Query('DELETE FROM persons WHERE id = :id')
  Future<void> deletePersonById(int id);

  @Query(
    'SELECT * FROM person_entries WHERE person_id = :personId ORDER BY entry_date DESC, id DESC',
  )
  Future<List<PersonEntry>> getEntriesByPerson(int personId);

  @Query('SELECT * FROM person_entries WHERE settlement_id IS NULL')
  Future<List<PersonEntry>> getAllOpenEntries();

  @Query(
    'SELECT * FROM person_entries WHERE settlement_id IS NULL AND due_date IS NOT NULL ORDER BY due_date ASC, id ASC',
  )
  Future<List<PersonEntry>> getOpenEntriesWithDueDate();

  @Query('SELECT * FROM person_entries WHERE id = :id')
  Future<PersonEntry?> getEntryById(int id);

  @insert
  Future<int> insertEntry(PersonEntry entry);

  @update
  Future<void> updateEntry(PersonEntry entry);

  @Query('DELETE FROM person_entries WHERE id = :id')
  Future<void> deleteEntryById(int id);

  @Query('SELECT * FROM person_entry_items WHERE entry_id = :entryId ORDER BY id ASC')
  Future<List<PersonEntryItem>> getItemsByEntry(int entryId);

  @Query(
    'SELECT * FROM person_entry_items WHERE entry_id IN (SELECT id FROM person_entries WHERE person_id = :personId) ORDER BY id ASC',
  )
  Future<List<PersonEntryItem>> getItemsByPerson(int personId);

  @insert
  Future<void> insertEntryItems(List<PersonEntryItem> items);

  @Query('DELETE FROM person_entry_items WHERE entry_id = :entryId')
  Future<void> deleteItemsByEntry(int entryId);

  @Query(
    'SELECT * FROM settlement_checkpoints WHERE person_id = :personId ORDER BY settled_at DESC, id DESC',
  )
  Future<List<SettlementCheckpoint>> getCheckpointsByPerson(int personId);

  @insert
  Future<int> insertCheckpoint(SettlementCheckpoint checkpoint);

  @Query(
    'UPDATE person_entries SET settlement_id = :checkpointId WHERE person_id = :personId AND settlement_id IS NULL',
  )
  Future<void> assignOpenEntriesToCheckpoint(int personId, int checkpointId);

  @Query(
    'UPDATE person_entries SET settlement_id = NULL WHERE settlement_id = :checkpointId',
  )
  Future<void> clearEntriesCheckpoint(int checkpointId);

  @Query('DELETE FROM settlement_checkpoints WHERE id = :checkpointId')
  Future<void> deleteCheckpointById(int checkpointId);

  // Read-only linked commitments
  @Query(
    'SELECT * FROM installment_plans WHERE person_id = :personId ORDER BY created_at DESC',
  )
  Future<List<InstallmentPlan>> getInstallmentPlansByPerson(int personId);

  @Query(
    'SELECT * FROM installments WHERE plan_id IN (SELECT id FROM installment_plans WHERE person_id = :personId)',
  )
  Future<List<Installment>> getInstallmentsForPersonPlans(int personId);

  @Query(
    'SELECT * FROM recurring_bills WHERE person_id = :personId ORDER BY created_at DESC',
  )
  Future<List<RecurringBill>> getRecurringBillsByPerson(int personId);

  @Query(
    'SELECT * FROM bill_occurrences WHERE bill_id IN (SELECT id FROM recurring_bills WHERE person_id = :personId)',
  )
  Future<List<BillOccurrence>> getBillOccurrencesForPersonBills(int personId);

  @Query(
    'SELECT * FROM cheques WHERE person_id = :personId ORDER BY due_date ASC, id DESC',
  )
  Future<List<Cheque>> getChequesByPerson(int personId);

  // Account & transaction helpers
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

  // Receipt reference checks for orphan cleanup
  @Query('SELECT * FROM person_entries WHERE receipt_path = :receiptPath')
  Future<List<PersonEntry>> getPersonEntriesByReceiptPath(String receiptPath);

  @Query('SELECT * FROM installment_payments WHERE receipt_path = :receiptPath')
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
    String receiptPath,
  );

  @Query('SELECT * FROM transactions WHERE receipt_path = :receiptPath')
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  );

  @Query('SELECT * FROM plan_attachments WHERE file_path = :filePath')
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath);

  @Query('SELECT * FROM cheques WHERE receipt_path = :receiptPath')
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath);

  @Query('SELECT * FROM bill_occurrences WHERE receipt_path = :receiptPath')
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(String receiptPath);

  @transaction
  Future<int> createEntryAtomic(
    PersonEntry entry,
    List<PersonEntryItem> items,
    int? accountId,
    String? txType,
    String? txNote,
  ) async {
    int? linkedTxId;
    if (accountId != null && txType != null) {
      final account = await getAccountById(accountId);
      if (account == null || account.isArchived) {
        throw StateError('حساب بانکی انتخاب‌شده فعال نیست');
      }
      linkedTxId = await insertAccountTransaction(
        AccountTransaction(
          accountId: accountId,
          type: txType,
          amount: entry.amount,
          dateEpoch: entry.entryDate,
          note: txNote,
          receiptPath: entry.receiptPath,
        ),
      );
      final nextBalance = txType == 'PERSON_SETTLEMENT_OUT'
          ? account.currentBalance - entry.amount
          : account.currentBalance + entry.amount;
      await updateAccountBalance(accountId, nextBalance);
    }

    final entryId = await insertEntry(
      PersonEntry(
        personId: entry.personId,
        type: entry.type,
        amount: entry.amount,
        title: entry.title,
        note: entry.note,
        entryDate: entry.entryDate,
        dueDate: entry.dueDate,
        trackingCode: entry.trackingCode,
        receiptPath: entry.receiptPath,
        linkedAccountTxId: linkedTxId,
        settlementId: null,
        targetEntryId: entry.targetEntryId,
      ),
    );

    if (items.isNotEmpty) {
      final persistedItems = items
          .map(
            (i) => PersonEntryItem(
              entryId: entryId,
              itemTitle: i.itemTitle,
              itemAmount: i.itemAmount,
            ),
          )
          .toList();
      await insertEntryItems(persistedItems);
    }
    return entryId;
  }

  @transaction
  Future<String> updateEntryAtomic(
    int entryId,
    String newType,
    int newAmount,
    String newTitle,
    String? newNote,
    int newEntryDate,
    int? newDueDate,
    String? newTrackingCode,
    String? newReceiptPath,
    int? accountId,
    String? txType,
    String? txNote,
    List<PersonEntryItem> items,
  ) async {
    final existing = await getEntryById(entryId);
    if (existing == null) {
      throw StateError('ردیف مورد نظر یافت نشد');
    }
    if (existing.settlementId != null) {
      throw StateError(
        'ردیف‌های دوره تسویه‌شده فقط‌خواندنی هستند؛ ابتدا دوره را بازگشایی کنید',
      );
    }

    if (existing.linkedAccountTxId != null) {
      await _revertLinkedTransaction(existing.linkedAccountTxId!);
    }

    int? nextLinkedTxId;
    if (accountId != null && txType != null) {
      final account = await getAccountById(accountId);
      if (account == null || account.isArchived) {
        throw StateError('حساب بانکی انتخاب‌شده فعال نیست');
      }
      nextLinkedTxId = await insertAccountTransaction(
        AccountTransaction(
          accountId: accountId,
          type: txType,
          amount: newAmount,
          dateEpoch: newEntryDate,
          note: txNote,
          receiptPath: newReceiptPath,
        ),
      );
      final nextBalance = txType == 'PERSON_SETTLEMENT_OUT'
          ? account.currentBalance - newAmount
          : account.currentBalance + newAmount;
      await updateAccountBalance(accountId, nextBalance);
    }

    await updateEntry(
      PersonEntry(
        id: existing.id,
        personId: existing.personId,
        type: newType,
        amount: newAmount,
        title: newTitle,
        note: newNote,
        entryDate: newEntryDate,
        dueDate: newDueDate,
        trackingCode: newTrackingCode,
        receiptPath: newReceiptPath,
        linkedAccountTxId: nextLinkedTxId,
        settlementId: existing.settlementId,
        targetEntryId: existing.targetEntryId,
      ),
    );

    await deleteItemsByEntry(entryId);
    if (items.isNotEmpty) {
      await insertEntryItems(
        items
            .map(
              (i) => PersonEntryItem(
                entryId: entryId,
                itemTitle: i.itemTitle,
                itemAmount: i.itemAmount,
              ),
            )
            .toList(),
      );
    }

    final oldPath = existing.receiptPath;
    if (oldPath != null &&
        oldPath.isNotEmpty &&
        oldPath != newReceiptPath &&
        await _isReceiptPathUnreferenced(oldPath)) {
      return oldPath;
    }
    return '';
  }

  @transaction
  Future<String> deleteEntryAtomic(int entryId) async {
    final existing = await getEntryById(entryId);
    if (existing == null) return '';
    if (existing.settlementId != null) {
      throw StateError(
        'ردیف‌های دوره تسویه‌شده فقط‌خواندنی هستند؛ ابتدا دوره را بازگشایی کنید',
      );
    }

    if (existing.linkedAccountTxId != null) {
      await _revertLinkedTransaction(existing.linkedAccountTxId!);
    }

    final path = existing.receiptPath;
    await deleteEntryById(entryId);

    if (path != null &&
        path.isNotEmpty &&
        await _isReceiptPathUnreferenced(path)) {
      return path;
    }
    return '';
  }

  @transaction
  Future<int> closeSettlementPeriodAtomic(
    int personId,
    int settledAt,
    String? note,
  ) async {
    final entries = await getEntriesByPerson(personId);
    final openEntries = entries.where((e) => e.settlementId == null).toList();
    if (openEntries.isEmpty) {
      throw StateError('رویداد بازی برای بستن دوره وجود ندارد');
    }
    var netBalance = 0;
    for (final entry in openEntries) {
      final sign = switch (entry.type) {
        'CREDIT_INCREASE' || 'PAYMENT_MADE' => 1,
        'DEBT_INCREASE' || 'PAYMENT_RECEIVED' => -1,
        _ => 0,
      };
      netBalance += sign * entry.amount;
    }
    if (netBalance != 0) {
      throw StateError('برای بستن دوره، تراز خالص شخص باید صفر باشد');
    }

    final checkpointId = await insertCheckpoint(
      SettlementCheckpoint(
        personId: personId,
        settledAt: settledAt,
        note: note,
      ),
    );
    await assignOpenEntriesToCheckpoint(personId, checkpointId);
    return checkpointId;
  }

  @transaction
  Future<void> reopenSettlementPeriodAtomic(
    int personId,
    int checkpointId,
  ) async {
    final checkpoints = await getCheckpointsByPerson(personId);
    final targetIdx = checkpoints.indexWhere((c) => c.id == checkpointId);
    if (targetIdx == -1) {
      throw StateError('نقطه تسویه مورد نظر یافت نشد');
    }
    // Reopen target and all newer checkpoints (index 0..targetIdx in DESC order)
    // so sequential period balances remain chronologically consistent.
    for (var i = 0; i <= targetIdx; i++) {
      final cpId = checkpoints[i].id;
      if (cpId == null) continue;
      await clearEntriesCheckpoint(cpId);
      await deleteCheckpointById(cpId);
    }
  }

  @transaction
  Future<List<String>> deletePersonAtomic(int personId) async {
    final entries = await getEntriesByPerson(personId);
    final candidateReceipts = <String>{
      for (final e in entries)
        if (e.receiptPath != null && e.receiptPath!.isNotEmpty) e.receiptPath!,
    };

    for (final entry in entries) {
      if (entry.linkedAccountTxId != null) {
        await _revertLinkedTransaction(entry.linkedAccountTxId!);
      }
    }

    await deletePersonById(personId);

    final orphans = <String>[];
    for (final path in candidateReceipts) {
      if (await _isReceiptPathUnreferenced(path)) {
        orphans.add(path);
      }
    }
    return orphans;
  }

  Future<void> _revertLinkedTransaction(int txId) async {
    final tx = await getAccountTransactionById(txId);
    if (tx == null) return;
    final account = await getAccountById(tx.accountId);
    if (account != null) {
      final revertedBalance = tx.type == 'PERSON_SETTLEMENT_OUT'
          ? account.currentBalance + tx.amount
          : account.currentBalance - tx.amount;
      await updateAccountBalance(account.id!, revertedBalance);
    }
    await deleteAccountTransactionById(txId);
  }

  Future<bool> _isReceiptPathUnreferenced(String receiptPath) async {
    final entries = await getPersonEntriesByReceiptPath(receiptPath);
    if (entries.isNotEmpty) return false;
    final payments = await getInstallmentPaymentsByReceiptPath(receiptPath);
    if (payments.isNotEmpty) return false;
    final txs = await getTransactionsByReceiptPath(receiptPath);
    if (txs.isNotEmpty) return false;
    final attachments = await getAttachmentsByFilePath(receiptPath);
    if (attachments.isNotEmpty) return false;
    final cheques = await getChequesByReceiptPath(receiptPath);
    if (cheques.isNotEmpty) return false;
    final occs = await getOccurrencesByReceiptPath(receiptPath);
    return occs.isEmpty;
  }
}
