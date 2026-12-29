import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/persons/data/datasources/person_dao.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';
import 'package:paapp/features/persons/data/models/person_entry_item.dart';
import 'package:paapp/features/persons/data/models/settlement_checkpoint.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';

class PersonLocalDataSource {
  final PersonDao _dao;

  const PersonLocalDataSource(this._dao);

  Future<List<Person>> getAllPersons() => _dao.getAllPersons();

  Future<Person?> getPersonById(int id) => _dao.getPersonById(id);

  Future<int> insertPerson(Person person) => _dao.insertPerson(person);

  Future<void> updatePerson(Person person) => _dao.updatePerson(person);

  Future<List<String>> deletePersonAtomic(int personId) =>
      _dao.deletePersonAtomic(personId);

  Future<List<PersonEntry>> getEntriesByPerson(int personId) =>
      _dao.getEntriesByPerson(personId);

  Future<List<PersonEntry>> getAllOpenEntries() => _dao.getAllOpenEntries();

  Future<List<PersonEntry>> getOpenEntriesWithDueDate() =>
      _dao.getOpenEntriesWithDueDate();

  Future<PersonEntry?> getEntryById(int id) => _dao.getEntryById(id);

  Future<List<PersonEntryItem>> getItemsByPerson(int personId) =>
      _dao.getItemsByPerson(personId);

  Future<List<SettlementCheckpoint>> getCheckpointsByPerson(int personId) =>
      _dao.getCheckpointsByPerson(personId);

  Future<AccountTransaction?> getAccountTransactionById(int txId) =>
      _dao.getAccountTransactionById(txId);

  Future<List<InstallmentPlan>> getInstallmentPlansByPerson(int personId) =>
      _dao.getInstallmentPlansByPerson(personId);

  Future<List<Installment>> getInstallmentsForPersonPlans(int personId) =>
      _dao.getInstallmentsForPersonPlans(personId);

  Future<List<RecurringBill>> getRecurringBillsByPerson(int personId) =>
      _dao.getRecurringBillsByPerson(personId);

  Future<List<BillOccurrence>> getBillOccurrencesForPersonBills(int personId) =>
      _dao.getBillOccurrencesForPersonBills(personId);

  Future<List<Cheque>> getChequesByPerson(int personId) =>
      _dao.getChequesByPerson(personId);

  Future<int> createEntryAtomic({
    required PersonEntry entry,
    required List<PersonEntryItem> items,
    int? accountId,
    String? txType,
    String? txNote,
  }) =>
      _dao.createEntryAtomic(entry, items, accountId, txType, txNote);

  Future<String?> updateEntryAtomic({
    required int entryId,
    required String newType,
    required int newAmount,
    required String newTitle,
    String? newNote,
    required int newEntryDate,
    int? newDueDate,
    String? newTrackingCode,
    String? newReceiptPath,
    int? accountId,
    String? txType,
    String? txNote,
    required List<PersonEntryItem> items,
  }) async {
    final orphan = await _dao.updateEntryAtomic(
      entryId,
      newType,
      newAmount,
      newTitle,
      newNote,
      newEntryDate,
      newDueDate,
      newTrackingCode,
      newReceiptPath,
      accountId,
      txType,
      txNote,
      items,
    );
    return orphan.isEmpty ? null : orphan;
  }

  Future<String?> deleteEntryAtomic(int entryId) async {
    final orphan = await _dao.deleteEntryAtomic(entryId);
    return orphan.isEmpty ? null : orphan;
  }

  Future<int> closeSettlementPeriodAtomic({
    required int personId,
    required int settledAt,
    String? note,
  }) =>
      _dao.closeSettlementPeriodAtomic(personId, settledAt, note);

  Future<void> reopenSettlementPeriodAtomic({
    required int personId,
    required int checkpointId,
  }) =>
      _dao.reopenSettlementPeriodAtomic(personId, checkpointId);
}
