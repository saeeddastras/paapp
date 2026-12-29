import 'package:flutter_test/flutter_test.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_transaction_activity_entity.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_dao.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_local_datasource.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/cheques/data/repositories/cheque_repository_impl.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/cheques/domain/services/cheque_coverage_calculator.dart';
import 'package:paapp/features/cheques/domain/usecases/bounce_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/create_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/delete_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/pass_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/revert_cheque_to_pending_usecase.dart';
import 'package:paapp/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/installments/data/datasources/installment_dao.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';
import 'package:paapp/features/installments/data/repositories/installment_repository_impl.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/jalali_schedule_generator.dart';
import 'package:paapp/features/installments/domain/usecases/batch_update_sayadi_ids_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/create_installment_plan_usecase.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_dao.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';
import 'package:paapp/features/recurring_bills/data/repositories/recurring_bill_repository_impl.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:shamsi_date/shamsi_date.dart';

class _SpyImageStorageService extends ImageStorageService {
  final List<String> deletedPaths = [];

  @override
  Future<void> deleteReceipt(String? relativePath) async {
    if (relativePath != null && relativePath.isNotEmpty) {
      deletedPaths.add(relativePath);
    }
  }
}

class _InMemoryFinanceStore {
  int planSeq = 0;
  int instSeq = 0;
  int paymentSeq = 0;
  int txSeq = 0;
  int guaranteeSeq = 0;
  int attachmentSeq = 0;
  int chequeSeq = 0;
  int billSeq = 0;
  int occSeq = 0;
  int catSeq = 0;

  final Map<int, Account> accounts = {};
  final Map<int, AccountTransaction> transactions = {};
  final Map<int, InstallmentPlan> plans = {};
  final Map<int, PlanGuarantee> guarantees = {};
  final Map<int, Installment> installments = {};
  final Map<int, InstallmentPayment> payments = {};
  final Map<int, PlanAttachment> attachments = {};
  final Map<int, Cheque> cheques = {};
  final Map<int, RecurringBill> bills = {};
  final Map<int, BillOccurrence> occurrences = {};
  final Map<int, Category> categories = {};
}

class _FakeAccountLocalDataSource implements AccountLocalDataSource {
  final _InMemoryFinanceStore store;
  _FakeAccountLocalDataSource(this.store);

  @override
  Future<List<Account>> getAllAccounts() async => store.accounts.values.toList();

  @override
  Future<List<Account>> getActiveAccounts() async =>
      store.accounts.values.where((a) => !a.isArchived).toList();

  @override
  Future<Account?> getAccountById(int id) async => store.accounts[id];

  @override
  Future<List<AccountTransaction>> getAccountTransactionsSince(
    int accountId,
    int sinceEpoch,
  ) async =>
      store.transactions.values
          .where((t) => t.accountId == accountId && t.dateEpoch >= sinceEpoch)
          .toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryChequeDao extends ChequeDao {
  final _InMemoryFinanceStore store;
  _InMemoryChequeDao(this.store);

  @override
  Future<List<Cheque>> getAllCheques() async {
    int rank(String status) {
      if (status == 'BOUNCED') return 0;
      if (status == 'PENDING') return 1;
      if (status == 'RETURNED') return 2;
      return 3;
    }

    final list = store.cheques.values.toList()
      ..sort((a, b) {
        final r = rank(a.status).compareTo(rank(b.status));
        if (r != 0) return r;
        final d = a.dueDate.compareTo(b.dueDate);
        return d != 0 ? d : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  @override
  Future<Cheque?> getChequeById(int id) async => store.cheques[id];

  @override
  Future<List<Cheque>> getPendingNonInstallmentIssuedChequesUpTo(
    int maxDueEpoch,
  ) async {
    final list = store.cheques.values
        .where(
          (c) =>
              c.type == 'ISSUED' &&
              (c.status == 'PENDING' || c.status == 'BOUNCED') &&
              c.installmentId == null &&
              c.billOccurrenceId == null &&
              c.dueDate <= maxDueEpoch,
        )
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  @override
  Future<List<Cheque>> getPendingIssuedCheques() async {
    final list = store.cheques.values
        .where((c) => c.type == 'ISSUED' && c.status == 'PENDING')
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  @override
  Future<List<Cheque>> getChequesByInstallment(int installmentId) async =>
      store.cheques.values
          .where((c) => c.installmentId == installmentId)
          .toList();

  @override
  Future<List<Cheque>> getChequesByBillOccurrence(int billOccurrenceId) async =>
      store.cheques.values
          .where((c) => c.billOccurrenceId == billOccurrenceId)
          .toList();

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async =>
      store.cheques.values
          .where((c) => c.receiptPath == receiptPath)
          .toList();

  @override
  Future<int> insertCheque(Cheque cheque) async {
    final id = ++store.chequeSeq;
    store.cheques[id] = Cheque(
      id: id,
      type: cheque.type,
      sayadiId: cheque.sayadiId,
      amount: cheque.amount,
      dueDate: cheque.dueDate,
      bankName: cheque.bankName,
      accountId: cheque.accountId,
      personId: cheque.personId,
      installmentId: cheque.installmentId,
      billOccurrenceId: cheque.billOccurrenceId,
      status: cheque.status,
      isSayadRegistered: cheque.isSayadRegistered,
      linkedAccountTxId: cheque.linkedAccountTxId,
      receiptPath: cheque.receiptPath,
      note: cheque.note,
    );
    return id;
  }

  @override
  Future<void> insertCheques(List<Cheque> cheques) async {
    for (final c in cheques) {
      await insertCheque(c);
    }
  }

  @override
  Future<void> updateCheque(Cheque cheque) async {
    if (cheque.id != null) store.cheques[cheque.id!] = cheque;
  }

  @override
  Future<void> deleteChequeById(int id) async {
    store.cheques.remove(id);
  }

  @override
  Future<Account?> getAccountById(int accountId) async =>
      store.accounts[accountId];

  @override
  Future<void> updateAccountBalance(int accountId, int newBalance) async {
    final existing = store.accounts[accountId];
    if (existing == null) return;
    store.accounts[accountId] = Account(
      id: existing.id,
      name: existing.name,
      cardNumber: existing.cardNumber,
      initialBalance: existing.initialBalance,
      currentBalance: newBalance,
      colorHex: existing.colorHex,
      includeInTotal: existing.includeInTotal,
      isArchived: existing.isArchived,
    );
  }

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) async {
    final id = ++store.txSeq;
    store.transactions[id] = AccountTransaction(
      id: id,
      accountId: transaction.accountId,
      categoryId: transaction.categoryId,
      type: transaction.type,
      amount: transaction.amount,
      dateEpoch: transaction.dateEpoch,
      note: transaction.note,
      receiptPath: transaction.receiptPath,
    );
    return id;
  }

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async =>
      store.transactions[txId];

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    store.transactions.remove(txId);
  }

  @override
  Future<Installment?> getInstallmentById(int id) async =>
      store.installments[id];

  @override
  Future<List<Installment>> getInstallmentsByPlan(int planId) async =>
      store.installments.values.where((i) => i.planId == planId).toList()
        ..sort((a, b) => a.installmentNumber.compareTo(b.installmentNumber));

  @override
  Future<void> updateInstallment(Installment installment) async {
    if (installment.id != null) store.installments[installment.id!] = installment;
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByInstallment(
    int installmentId,
  ) async =>
      store.payments.values
          .where((p) => p.installmentId == installmentId)
          .toList();

  @override
  Future<int> insertInstallmentPayment(InstallmentPayment payment) async {
    final id = ++store.paymentSeq;
    store.payments[id] = InstallmentPayment(
      id: id,
      installmentId: payment.installmentId,
      amount: payment.amount,
      paidDate: payment.paidDate,
      isEarlySettlement: payment.isEarlySettlement,
      trackingCode: payment.trackingCode,
      receiptPath: payment.receiptPath,
      linkedAccountTxId: payment.linkedAccountTxId,
      note: payment.note,
      createdAt: payment.createdAt,
    );
    return id;
  }

  @override
  Future<void> deletePaymentsByLinkedTxId(int linkedTxId) async {
    store.payments.removeWhere((_, p) => p.linkedAccountTxId == linkedTxId);
  }

  @override
  Future<InstallmentPlan?> getPlanById(int planId) async => store.plans[planId];

  @override
  Future<void> updatePlan(InstallmentPlan plan) async {
    if (plan.id != null) store.plans[plan.id!] = plan;
  }

  @override
  Future<BillOccurrence?> getBillOccurrenceById(int id) async =>
      store.occurrences[id];

  @override
  Future<void> updateBillOccurrence(BillOccurrence occurrence) async {
    if (occurrence.id != null) store.occurrences[occurrence.id!] = occurrence;
  }

  @override
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
    String receiptPath,
  ) async =>
      store.payments.values
          .where((p) => p.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
    String receiptPath,
  ) async =>
      store.occurrences.values
          .where((o) => o.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  ) async =>
      store.transactions.values
          .where((t) => t.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async =>
      store.attachments.values.where((a) => a.filePath == filePath).toList();
}

class _SharedInstallmentDao extends InstallmentDao {
  final _InMemoryFinanceStore store;
  _SharedInstallmentDao(this.store);

  @override
  Future<List<InstallmentPlan>> getAllPlans() async => store.plans.values.toList();

  @override
  Future<InstallmentPlan?> getPlanById(int planId) async => store.plans[planId];

  @override
  Future<int> insertPlan(InstallmentPlan plan) async {
    final id = ++store.planSeq;
    store.plans[id] = InstallmentPlan(
      id: id,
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
      isCompleted: plan.isCompleted,
      status: plan.status,
      note: plan.note,
      createdAt: plan.createdAt,
    );
    return id;
  }

  @override
  Future<void> updatePlan(InstallmentPlan plan) async {
    if (plan.id != null) store.plans[plan.id!] = plan;
  }

  @override
  Future<void> deletePlanById(int planId) async {
    store.plans.remove(planId);
    store.guarantees.removeWhere((_, g) => g.planId == planId);
    store.attachments.removeWhere((_, a) => a.planId == planId);
    final instIds = store.installments.values
        .where((i) => i.planId == planId)
        .map((i) => i.id!)
        .toSet();
    for (final id in instIds) {
      store.installments.remove(id);
    }
    store.payments.removeWhere((_, p) => instIds.contains(p.installmentId));
  }

  @override
  Future<List<PlanGuarantee>> getAllGuarantees() async =>
      store.guarantees.values.toList();

  @override
  Future<List<PlanGuarantee>> getGuaranteesByPlan(int planId) async =>
      store.guarantees.values.where((g) => g.planId == planId).toList();

  @override
  Future<void> insertGuarantees(List<PlanGuarantee> rows) async {
    for (final r in rows) {
      final id = ++store.guaranteeSeq;
      store.guarantees[id] = PlanGuarantee(
        id: id,
        planId: r.planId,
        guaranteeType: r.guaranteeType,
        name: r.name,
        phone: r.phone,
        amount: r.amount,
        sayadiId: r.sayadiId,
        note: r.note,
      );
    }
  }

  @override
  Future<void> deleteGuaranteesByPlan(int planId) async {
    store.guarantees.removeWhere((_, g) => g.planId == planId);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByPlan(int planId) async =>
      store.attachments.values.where((a) => a.planId == planId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<PlanAttachment?> getAttachmentById(int id) async =>
      store.attachments[id];

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async =>
      store.attachments.values.where((a) => a.filePath == filePath).toList();

  @override
  Future<int> insertAttachment(PlanAttachment attachment) async {
    final id = ++store.attachmentSeq;
    store.attachments[id] = PlanAttachment(
      id: id,
      planId: attachment.planId,
      billId: attachment.billId,
      kind: attachment.kind,
      title: attachment.title,
      filePath: attachment.filePath,
      createdAt: attachment.createdAt,
    );
    return id;
  }

  @override
  Future<void> deleteAttachmentById(int id) async {
    store.attachments.remove(id);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async =>
      store.cheques.values
          .where((c) => c.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<Cheque>> getChequesByInstallment(int installmentId) async =>
      store.cheques.values
          .where((c) => c.installmentId == installmentId)
          .toList();

  @override
  Future<int> insertCheque(Cheque cheque) =>
      _InMemoryChequeDao(store).insertCheque(cheque);

  @override
  Future<void> updateCheque(Cheque cheque) =>
      _InMemoryChequeDao(store).updateCheque(cheque);

  @override
  Future<List<BillOccurrence>> getBillOccurrencesByReceiptPath(
    String receiptPath,
  ) async =>
      store.occurrences.values
          .where((o) => o.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<Installment>> getAllInstallments() async =>
      store.installments.values.toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  @override
  Future<List<Installment>> getInstallmentsByPlan(int planId) async =>
      store.installments.values.where((i) => i.planId == planId).toList()
        ..sort((a, b) => a.installmentNumber.compareTo(b.installmentNumber));

  @override
  Future<Installment?> getInstallmentById(int id) async =>
      store.installments[id];

  @override
  Future<List<Installment>> getUnpaidInstallments() async =>
      store.installments.values
          .where((i) => (i.paidAmount + i.waivedAmount) < i.amount)
          .toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  @override
  Future<List<Installment>> getOverdueInstallments(int nowEpoch) async =>
      store.installments.values
          .where(
            (i) =>
                (i.paidAmount + i.waivedAmount) < i.amount &&
                i.dueDate < nowEpoch,
          )
          .toList();

  @override
  Future<int> insertInstallment(Installment row) async {
    final id = ++store.instSeq;
    store.installments[id] = Installment(
      id: id,
      planId: row.planId,
      installmentNumber: row.installmentNumber,
      amount: row.amount,
      paidAmount: row.paidAmount,
      waivedAmount: row.waivedAmount,
      dueDate: row.dueDate,
      chequeSayadiId: row.chequeSayadiId,
      note: row.note,
    );
    return id;
  }

  @override
  Future<void> insertInstallments(List<Installment> rows) async {
    for (final r in rows) {
      await insertInstallment(r);
    }
  }

  @override
  Future<void> updateInstallment(Installment installment) async {
    if (installment.id != null) store.installments[installment.id!] = installment;
  }

  @override
  Future<void> updateInstallments(List<Installment> rows) async {
    for (final r in rows) {
      await updateInstallment(r);
    }
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByInstallment(
    int installmentId,
  ) async =>
      store.payments.values
          .where((p) => p.installmentId == installmentId)
          .toList();

  @override
  Future<List<InstallmentPayment>> getPaymentsByPlan(int planId) async {
    final ids = store.installments.values
        .where((i) => i.planId == planId)
        .map((i) => i.id)
        .toSet();
    return store.payments.values
        .where((p) => ids.contains(p.installmentId))
        .toList();
  }

  @override
  Future<InstallmentPayment?> getPaymentById(int paymentId) async =>
      store.payments[paymentId];

  @override
  Future<List<InstallmentPayment>> getEarlySettlementPaymentsByPlan(
    int planId,
  ) async =>
      const [];

  @override
  Future<List<InstallmentPayment>> getPaymentsByReceiptPath(
    String receiptPath,
  ) async =>
      store.payments.values
          .where((p) => p.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  ) async =>
      store.transactions.values
          .where((t) => t.receiptPath == receiptPath)
          .toList();

  @override
  Future<int> insertPayment(InstallmentPayment payment) =>
      _InMemoryChequeDao(store).insertInstallmentPayment(payment);

  @override
  Future<void> deletePaymentById(int paymentId) async {
    store.payments.remove(paymentId);
  }

  @override
  Future<void> deleteEarlySettlementPaymentsByPlan(int planId) async {}

  @override
  Future<Account?> getAccountById(int accountId) async =>
      store.accounts[accountId];

  @override
  Future<void> updateAccountBalance(int accountId, int newBalance) =>
      _InMemoryChequeDao(store).updateAccountBalance(accountId, newBalance);

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) =>
      _InMemoryChequeDao(store).insertAccountTransaction(transaction);

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async =>
      store.transactions[txId];

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    store.transactions.remove(txId);
  }
}

class _SharedRecurringBillDao extends RecurringBillDao {
  final _InMemoryFinanceStore store;
  _SharedRecurringBillDao(this.store);

  @override
  Future<List<RecurringBill>> getAllBills() async => store.bills.values.toList();

  @override
  Future<List<RecurringBill>> getActiveBills() async =>
      store.bills.values.where((b) => b.isActive).toList();

  @override
  Future<RecurringBill?> getBillById(int billId) async => store.bills[billId];

  @override
  Future<int> insertBill(RecurringBill bill) async {
    final id = ++store.billSeq;
    store.bills[id] = RecurringBill(
      id: id,
      title: bill.title,
      billKind: bill.billKind,
      billIdentifier: bill.billIdentifier,
      categoryId: bill.categoryId,
      defaultAmount: bill.defaultAmount,
      isVariableAmount: bill.isVariableAmount,
      billingCycle: bill.billingCycle,
      dueDayOfMonth: bill.dueDayOfMonth,
      paymentMethod: bill.paymentMethod,
      activeMonthsMask: bill.activeMonthsMask,
      personId: bill.personId,
      defaultAccountId: bill.defaultAccountId,
      reminderDaysJson: bill.reminderDaysJson,
      renewalReminderDays: bill.renewalReminderDays,
      startDate: bill.startDate,
      endDate: bill.endDate,
      isActive: bill.isActive,
      note: bill.note,
      createdAt: bill.createdAt,
    );
    return id;
  }

  @override
  Future<void> updateBill(RecurringBill bill) async {
    if (bill.id != null) store.bills[bill.id!] = bill;
  }

  @override
  Future<void> deleteBillById(int billId) async {
    store.bills.remove(billId);
    store.occurrences.removeWhere((_, o) => o.billId == billId);
    store.attachments.removeWhere((_, a) => a.billId == billId);
  }

  @override
  Future<List<BillOccurrence>> getAllOccurrences() async =>
      store.occurrences.values.toList();

  @override
  Future<List<BillOccurrence>> getOccurrencesByBill(int billId) async =>
      store.occurrences.values.where((o) => o.billId == billId).toList();

  @override
  Future<BillOccurrence?> getOccurrenceById(int id) async =>
      store.occurrences[id];

  @override
  Future<List<BillOccurrence>> getPendingOccurrencesUpTo(int maxDueEpoch) async =>
      store.occurrences.values
          .where((o) => o.status == 'PENDING' && o.dueDate <= maxDueEpoch)
          .toList();

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
    String receiptPath,
  ) async =>
      store.occurrences.values
          .where((o) => o.receiptPath == receiptPath)
          .toList();

  @override
  Future<int> insertOccurrenceIgnore(BillOccurrence occurrence) async {
    final dup = store.occurrences.values.any(
      (o) =>
          o.billId == occurrence.billId && o.periodKey == occurrence.periodKey,
    );
    if (dup) return 0;
    final id = ++store.occSeq;
    store.occurrences[id] = BillOccurrence(
      id: id,
      billId: occurrence.billId,
      periodKey: occurrence.periodKey,
      dueDate: occurrence.dueDate,
      expectedAmount: occurrence.expectedAmount,
      paidAmount: occurrence.paidAmount,
      status: occurrence.status,
      paidDate: occurrence.paidDate,
      trackingCode: occurrence.trackingCode,
      receiptPath: occurrence.receiptPath,
      linkedAccountTxId: occurrence.linkedAccountTxId,
      note: occurrence.note,
    );
    return id;
  }

  @override
  Future<void> insertOccurrencesIgnore(List<BillOccurrence> occurrences) async {
    for (final o in occurrences) {
      await insertOccurrenceIgnore(o);
    }
  }

  @override
  Future<void> updateOccurrence(BillOccurrence occurrence) async {
    if (occurrence.id != null) store.occurrences[occurrence.id!] = occurrence;
  }

  @override
  Future<void> updateOccurrences(List<BillOccurrence> occurrences) async {
    for (final o in occurrences) {
      await updateOccurrence(o);
    }
  }

  @override
  Future<List<Category>> getExpenseCategories() async =>
      store.categories.values.where((c) => c.type == 'EXPENSE').toList();

  @override
  Future<int> insertCategory(Category category) async {
    final id = ++store.catSeq;
    store.categories[id] = Category(
      id: id,
      name: category.name,
      type: category.type,
      iconName: category.iconName,
      colorHex: category.colorHex,
    );
    return id;
  }

  @override
  Future<Account?> getAccountById(int accountId) async =>
      store.accounts[accountId];

  @override
  Future<void> updateAccountBalance(int accountId, int newBalance) =>
      _InMemoryChequeDao(store).updateAccountBalance(accountId, newBalance);

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) =>
      _InMemoryChequeDao(store).insertAccountTransaction(transaction);

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async =>
      store.transactions[txId];

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    store.transactions.remove(txId);
  }

  @override
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
    String receiptPath,
  ) async =>
      store.payments.values
          .where((p) => p.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  ) async =>
      store.transactions.values
          .where((t) => t.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<PlanAttachment>> getAttachmentsByBill(int billId) async =>
      store.attachments.values.where((a) => a.billId == billId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<PlanAttachment?> getAttachmentById(int id) async =>
      store.attachments[id];

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async =>
      store.attachments.values.where((a) => a.filePath == filePath).toList();

  @override
  Future<int> insertAttachment(PlanAttachment attachment) =>
      _SharedInstallmentDao(store).insertAttachment(attachment);

  @override
  Future<void> deleteAttachmentById(int id) async {
    store.attachments.remove(id);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async =>
      store.cheques.values
          .where((c) => c.receiptPath == receiptPath)
          .toList();
}

void main() {
  late _InMemoryFinanceStore store;
  late _SpyImageStorageService imageSpy;
  late ChequeRepositoryImpl chequeRepo;
  late InstallmentRepositoryImpl installmentRepo;
  late RecurringBillRepositoryImpl billRepo;

  setUp(() {
    store = _InMemoryFinanceStore();
    imageSpy = _SpyImageStorageService();
    store.accounts[1] = const Account(
      id: 1,
      name: 'جاری ملت',
      initialBalance: 10000000,
      currentBalance: 10000000,
      colorHex: '#1E88E5',
    );
    store.accounts[2] = const Account(
      id: 2,
      name: 'بایگانی',
      initialBalance: 5000000,
      currentBalance: 5000000,
      colorHex: '#616161',
      isArchived: true,
    );

    chequeRepo = ChequeRepositoryImpl(
      ChequeLocalDataSource(_InMemoryChequeDao(store)),
      imageStorageService: imageSpy,
    );
    installmentRepo = InstallmentRepositoryImpl(
      InstallmentLocalDataSource(_SharedInstallmentDao(store)),
      imageStorageService: imageSpy,
    );
    billRepo = RecurringBillRepositoryImpl(
      RecurringBillLocalDataSource(_SharedRecurringBillDao(store)),
      imageStorageService: imageSpy,
    );
  });

  group('Cheque State Machine & Atomic Pass/Revert', () {
    test(
        'passChequeAtomic for standalone ISSUED & RECEIVED updates balance, creates CHEQUE_PASS_* tx, and revertToPending restores atomically',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final dueEpoch = JalaliDateUtils.epochFromJalali(today);

      final issuedRes = await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.issued,
          sayadiId: '۱۱۱۱۲۲۲۲۳۳۳۳۴۴۴۴',
          amount: 3000000,
          dueDateEpoch: dueEpoch,
          bankName: 'بانک ملت',
          accountId: 1,
        ),
      );
      expect(issuedRes, isA<Success<int>>());
      final issuedId = (issuedRes as Success<int>).data;

      final receivedRes = await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.received,
          sayadiId: '5555666677778888',
          amount: 4500000,
          dueDateEpoch: dueEpoch,
          bankName: 'بانک سامان',
          accountId: 1,
        ),
      );
      final receivedId = (receivedRes as Success<int>).data;

      // Pass issued -> balance 10M - 3M = 7M
      expect(
        await PassChequeUseCase(chequeRepo)(
          PassChequeParams(
            chequeId: issuedId,
            accountId: 1,
            passDateEpoch: dueEpoch,
          ),
        ),
        isA<Success<void>>(),
      );
      expect(store.accounts[1]!.currentBalance, 7000000);
      expect(
        store.transactions.values.firstWhere((t) => t.amount == 3000000).type,
        'CHEQUE_PASS_OUT',
      );

      // Cannot bounce a PASSED cheque directly
      expect(
        await BounceChequeUseCase(chequeRepo)(issuedId),
        isA<Err<void>>(),
      );

      // Pass received -> balance 7M + 4.5M = 11.5M
      expect(
        await PassChequeUseCase(chequeRepo)(
          PassChequeParams(
            chequeId: receivedId,
            accountId: 1,
            passDateEpoch: dueEpoch,
          ),
        ),
        isA<Success<void>>(),
      );
      expect(store.accounts[1]!.currentBalance, 11500000);
      expect(
        store.transactions.values.firstWhere((t) => t.amount == 4500000).type,
        'CHEQUE_PASS_IN',
      );

      // AccountRepositoryImpl recognizes CHEQUE_PASS_IN & CHEQUE_PASS_OUT directions
      final accRepo = AccountRepositoryImpl(_FakeAccountLocalDataSource(store));
      final reportRes = await accRepo.getAccountMonthlyReport(1, days: 30);
      final report = (reportRes as Success<AccountMonthlyReportEntity>).data;
      expect(report.totalDepositsToman, 4500000);
      expect(report.totalWithdrawalsToman, 3000000);

      // Revert both to PENDING -> balance returns to 10M and transactions deleted
      expect(
        await RevertChequeToPendingUseCase(chequeRepo)(issuedId),
        isA<Success<void>>(),
      );
      expect(
        await RevertChequeToPendingUseCase(chequeRepo)(receivedId),
        isA<Success<void>>(),
      );
      expect(store.accounts[1]!.currentBalance, 10000000);
      expect(store.transactions, isEmpty);
      expect(store.cheques[issuedId]!.status, 'PENDING');
      expect(store.cheques[receivedId]!.status, 'PENDING');
    });

    test(
        'autoCreateCheques + passChequeAtomic settles linked Installment & Plan, and revertToPending reopens both',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 1,
        installmentAmount: 2500000,
        firstDueDate: today,
        intervalType: InstallmentIntervalType.monthly,
        sayadiByInstallmentNumber: const {1: '9999888877776666'},
      );

      final planId = (await CreateInstallmentPlanUseCase(installmentRepo)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.storeBnpl,
          subType: InstallmentSubType.storeCheque,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'لپ‌تاپ چکی',
          providerName: 'فروشگاه آوا',
          defaultAccountId: 1,
          totalAmount: 2500000,
          totalCount: 1,
          autoCreateCheques: true,
          isSayadRegistered: false,
          scheduleRows: rows,
        ),
      ) as Success<int>)
          .data;

      expect(store.cheques.length, 1);
      final linkedCheque = store.cheques.values.first;
      expect(linkedCheque.installmentId, isNotNull);
      expect(linkedCheque.sayadiId, '9999888877776666');
      expect(linkedCheque.isSayadRegistered, isFalse);

      // Updating Sayadi ID via BatchUpdateSayadiIdsUseCase syncs to linked Cheque
      expect(
        await BatchUpdateSayadiIdsUseCase(installmentRepo)(
          planId: planId,
          sayadiByInstallmentId: {
            linkedCheque.installmentId!: '1234123412341234',
          },
        ),
        isA<Success<void>>(),
      );
      expect(store.cheques[linkedCheque.id!]!.sayadiId, '1234123412341234');

      // Pass cheque -> auto-settles installment & marks plan completed
      await PassChequeUseCase(chequeRepo)(
        PassChequeParams(
          chequeId: linkedCheque.id!,
          accountId: 1,
          passDateEpoch: JalaliDateUtils.epochFromJalali(today),
        ),
      );
      expect(store.accounts[1]!.currentBalance, 7500000);
      expect(store.installments[linkedCheque.installmentId!]!.paidAmount, 2500000);
      expect(store.plans[planId]!.isCompleted, isTrue);
      expect(store.payments.length, 1);

      // Revert cheque -> refunds account, deletes InstallmentPayment, reopens installment & plan
      await RevertChequeToPendingUseCase(chequeRepo)(linkedCheque.id!);
      expect(store.accounts[1]!.currentBalance, 10000000);
      expect(store.installments[linkedCheque.installmentId!]!.paidAmount, 0);
      expect(store.plans[planId]!.isCompleted, isFalse);
      expect(store.payments, isEmpty);
    });

    test(
        'passChequeAtomic settles linked BillOccurrence and revertToPending restores PENDING',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final todayEpoch = JalaliDateUtils.epochFromJalali(today);

      final billId = (await billRepo.createBill(
        CreateRecurringBillParams(
          title: 'اجاره مغازه',
          billKind: RecurringBillKind.housing,
          defaultAmount: 4000000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          paymentMethod: BillPaymentMethod.cheque,
          defaultAccountId: 1,
          startDateEpoch: todayEpoch,
        ),
      ) as Success<int>)
          .data;
      await billRepo.generateOccurrencesForMonth(today);

      final occId = store.occurrences.values
          .firstWhere((o) => o.billId == billId)
          .id!;

      final chequeId = (await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.issued,
          amount: 4000000,
          dueDateEpoch: todayEpoch,
          bankName: 'بانک ملت',
          accountId: 1,
          billOccurrenceId: occId,
        ),
      ) as Success<int>)
          .data;

      await PassChequeUseCase(chequeRepo)(
        PassChequeParams(
          chequeId: chequeId,
          accountId: 1,
          passDateEpoch: todayEpoch,
        ),
      );
      expect(store.accounts[1]!.currentBalance, 6000000);
      expect(store.occurrences[occId]!.status, 'PAID');
      expect(store.occurrences[occId]!.paidAmount, 4000000);

      await RevertChequeToPendingUseCase(chequeRepo)(chequeId);
      expect(store.accounts[1]!.currentBalance, 10000000);
      expect(store.occurrences[occId]!.status, 'PENDING');
      expect(store.occurrences[occId]!.paidAmount, 0);
    });

    test('bounce, return, validation, and orphan WebP cleanup on delete',
        () async {
      final todayEpoch =
          JalaliDateUtils.epochFromJalali(JalaliDateUtils.todayJalali());

      final badSayadi = await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.issued,
          sayadiId: '1234',
          amount: 1000000,
          dueDateEpoch: todayEpoch,
          bankName: 'بانک ملت',
        ),
      );
      expect(badSayadi, isA<Err<int>>());
      expect((badSayadi as Err<int>).failure, isA<ValidationFailure>());

      final chId = (await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.issued,
          amount: 1000000,
          dueDateEpoch: todayEpoch,
          bankName: 'بانک ملت',
          receiptPath: 'receipts/cheque_1.webp',
        ),
      ) as Success<int>)
          .data;

      expect(
        await BounceChequeUseCase(chequeRepo)(chId, note: 'کسر موجودی'),
        isA<Success<void>>(),
      );
      expect(store.cheques[chId]!.status, 'BOUNCED');

      expect(
        await ReturnChequeUseCase(chequeRepo)(chId),
        isA<Success<void>>(),
      );
      expect(store.cheques[chId]!.status, 'RETURNED');

      expect(
        await DeleteChequeUseCase(chequeRepo)(chId),
        isA<Success<void>>(),
      );
      expect(imageSpy.deletedPaths, ['receipts/cheque_1.webp']);
    });
  });

  group('ChequeCoverageCalculator & Dashboard Safe-to-Spend (No Double Counting)',
      () {
    test('detects 7-day & 30-day per-account deficits and ignores archived/received',
        () {
      final today = Jalali(1405, 5, 10);
      final warnings = ChequeCoverageCalculator.calculateWarnings(
        today: today,
        accounts: const [
          AccountEntity(
            id: 1,
            name: 'جاری ملت',
            initialBalance: 5000000,
            currentBalance: 5000000,
          ),
          AccountEntity(
            id: 2,
            name: 'جاری سامان',
            initialBalance: 10000000,
            currentBalance: 10000000,
          ),
        ],
        cheques: [
          // Account 1: 7M due in 3 days -> 7-day deficit 2M
          ChequeEntity(
            id: 1,
            type: ChequeType.issued,
            amount: 7000000,
            dueDate:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 3)),
            bankName: 'ملت',
            accountId: 1,
          ),
          // Account 2: 14M due in 20 days -> 30-day deficit 4M
          ChequeEntity(
            id: 2,
            type: ChequeType.issued,
            amount: 14000000,
            dueDate: JalaliDateUtils.epochFromJalali(
              JalaliDateUtils.addDays(today, 20),
            ),
            bankName: 'سامان',
            accountId: 2,
          ),
          // Received cheque on Account 1 should not trigger deficit
          ChequeEntity(
            id: 3,
            type: ChequeType.received,
            amount: 50000000,
            dueDate:
                JalaliDateUtils.epochFromJalali(JalaliDateUtils.addDays(today, 1)),
            bankName: 'صادرات',
            accountId: 1,
          ),
        ],
      );

      expect(warnings.length, 2);
      expect(warnings[0].accountId, 1);
      expect(warnings[0].windowDays, 7);
      expect(warnings[0].deficitAmount, 2000000);
      expect(warnings[1].accountId, 2);
      expect(warnings[1].windowDays, 30);
      expect(warnings[1].deficitAmount, 4000000);
    });

    test(
        'DashboardRepositoryImpl deducts standalone issued cheques without double-counting installment-linked cheques',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final todayEpoch = JalaliDateUtils.epochFromJalali(today);

      // 1) Cheque-based installment plan due today: 2,000,000 + autoCreateCheques=true
      await CreateInstallmentPlanUseCase(installmentRepo)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.storeBnpl,
          subType: InstallmentSubType.storeCheque,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'موبایل چکی',
          providerName: 'فروشگاه',
          defaultAccountId: 1,
          totalAmount: 2000000,
          totalCount: 1,
          autoCreateCheques: true,
          scheduleRows: JalaliScheduleGenerator.generate(
            totalCount: 1,
            installmentAmount: 2000000,
            firstDueDate: today,
            intervalType: InstallmentIntervalType.monthly,
          ),
        ),
      );

      // 2) Standalone ISSUED cheque due today: 1,500,000 (MUST deduct)
      await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.issued,
          amount: 1500000,
          dueDateEpoch: todayEpoch,
          bankName: 'بانک ملت',
          accountId: 1,
        ),
      );

      // 3) Standalone RECEIVED cheque due today: 5,000,000 (MUST NOT deduct)
      await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.received,
          amount: 5000000,
          dueDateEpoch: todayEpoch,
          bankName: 'بانک صادرات',
        ),
      );

      final dashRepo = DashboardRepositoryImpl(
        accountLocalDataSource: _FakeAccountLocalDataSource(store),
        installmentLocalDataSource:
            InstallmentLocalDataSource(_SharedInstallmentDao(store)),
        recurringBillLocalDataSource:
            RecurringBillLocalDataSource(_SharedRecurringBillDao(store)),
        chequeLocalDataSource: ChequeLocalDataSource(_InMemoryChequeDao(store)),
      );

      final summary =
          (await dashRepo.getSummary() as Success<DashboardSummaryEntity>).data;
      expect(summary.totalBalance, 10000000);
      expect(summary.monthlyInstallmentsCommitment, 2000000);
      expect(summary.monthlyChequesCommitment, 1500000);
      expect(summary.monthlyObligations, 3500000);
      // 10,000,000 - (2,000,000 + 1,500,000) = 6,500,000 (no double counting!)
      expect(summary.safeToSpend, 6500000);
    });
  });

  group('LOAN_RECEIVED & Unified plan_attachments', () {
    test(
        'depositLoanPrincipalToAccount creates LOAN_RECEIVED tx (deposit, never INCOME) and sets loanTxId',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final planId = (await CreateInstallmentPlanUseCase(installmentRepo)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          subType: InstallmentSubType.bankGeneral,
          paymentMethod: InstallmentPaymentMethod.autoDebit,
          title: 'وام ۲۰ میلیونی',
          providerName: 'بانک ملی',
          principalAmount: 20000000,
          defaultAccountId: 1,
          depositLoanPrincipalToAccount: true,
          depositLoanAccountId: 1,
          totalAmount: 24000000,
          totalCount: 1,
          scheduleRows: JalaliScheduleGenerator.generate(
            totalCount: 1,
            installmentAmount: 24000000,
            firstDueDate: JalaliDateUtils.addMonthsWithClamping(today, 1),
            intervalType: InstallmentIntervalType.monthly,
          ),
        ),
      ) as Success<int>)
          .data;

      // Balance increased from 10M to 30M
      expect(store.accounts[1]!.currentBalance, 30000000);
      expect(store.transactions.length, 1);
      final tx = store.transactions.values.first;
      expect(tx.type, 'LOAN_RECEIVED');
      expect(tx.amount, 20000000);

      final detail = (await installmentRepo.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(detail.plan.loanTxId, tx.id);
      expect(detail.plan.hasLoanDeposit, isTrue);

      // AccountRepositoryImpl includes LOAN_RECEIVED in deposits, titled properly
      final accRepo = AccountRepositoryImpl(_FakeAccountLocalDataSource(store));
      final report = (await accRepo.getAccountMonthlyReport(1, days: 30)
              as Success<AccountMonthlyReportEntity>)
          .data;
      expect(report.totalDepositsToman, 20000000);
      expect(
        report.transactions.first.direction,
        AccountTransactionDirection.deposit,
      );
    });

    test(
        'plan_attachments add/list/delete and plan/bill deletion clean up orphan WebP files',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final planId = (await CreateInstallmentPlanUseCase(installmentRepo)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          title: 'وام با سند',
          providerName: 'بانک ملت',
          totalAmount: 2000000,
          totalCount: 1,
          scheduleRows: JalaliScheduleGenerator.generate(
            totalCount: 1,
            installmentAmount: 2000000,
            firstDueDate: today,
            intervalType: InstallmentIntervalType.monthly,
          ),
        ),
      ) as Success<int>)
          .data;

      final att1 = (await installmentRepo.addPlanAttachment(
        planId: planId,
        kind: PlanAttachmentKind.contract,
        title: 'قرارداد تسهیلات',
        filePath: 'receipts/contract_1.webp',
      ) as Success<int>)
          .data;
      await installmentRepo.addPlanAttachment(
        planId: planId,
        kind: PlanAttachmentKind.warranty,
        filePath: 'receipts/warranty_1.webp',
      );

      final list = (await installmentRepo.getPlanAttachments(planId)
              as Success<List<PlanAttachmentEntity>>)
          .data;
      expect(list.length, 2);

      await installmentRepo.deletePlanAttachment(att1);
      expect(imageSpy.deletedPaths, ['receipts/contract_1.webp']);

      await installmentRepo.deletePlan(planId);
      expect(
        imageSpy.deletedPaths,
        ['receipts/contract_1.webp', 'receipts/warranty_1.webp'],
      );

      // Bill attachments
      final billId = (await billRepo.createBill(
        CreateRecurringBillParams(
          title: 'اجاره خانه',
          billKind: RecurringBillKind.housing,
          defaultAmount: 10000000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          startDateEpoch: JalaliDateUtils.epochFromJalali(today),
        ),
      ) as Success<int>)
          .data;

      await billRepo.addBillAttachment(
        billId: billId,
        kind: PlanAttachmentKind.contract,
        title: 'اجاره‌نامه',
        filePath: 'receipts/lease_1.webp',
      );
      expect(
        (await billRepo.getBillAttachments(billId)
                as Success<List<PlanAttachmentEntity>>)
            .data
            .length,
        1,
      );
      await billRepo.deleteBill(billId);
      expect(imageSpy.deletedPaths.contains('receipts/lease_1.webp'), isTrue);
    });

    test(
        'DashboardSummary separates overdue vs nearest installments, shows nearest cheques & computes extended reports',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final overdueDate = JalaliDateUtils.addDays(today, -5);
      final nearDate = JalaliDateUtils.addDays(today, 3);
      final laterDate = JalaliDateUtils.addDays(today, 35);

      // Plan with 1 paid installment in this month (when today.day > 1) or 1 overdue + 1 upcoming
      await CreateInstallmentPlanUseCase(installmentRepo)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          subType: InstallmentSubType.bankGeneral,
          paymentMethod: InstallmentPaymentMethod.autoDebit,
          title: 'وام مسکن',
          providerName: 'بانک مسکن',
          totalAmount: 6000000,
          totalCount: 2,
          scheduleRows: [
            JalaliScheduleGenerator.generate(
              totalCount: 1,
              installmentAmount: 2500000,
              firstDueDate: overdueDate,
              intervalType: InstallmentIntervalType.monthly,
            ).first,
            JalaliScheduleGenerator.generate(
              totalCount: 1,
              installmentAmount: 3500000,
              firstDueDate: nearDate,
              intervalType: InstallmentIntervalType.monthly,
            ).first.copyWith(installmentNumber: 2),
          ],
        ),
      );

      // Received cheque + standalone issued cheque
      await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.received,
          amount: 4000000,
          dueDateEpoch: JalaliDateUtils.epochFromJalali(laterDate),
          bankName: 'بانک سپه',
        ),
      );
      await CreateChequeUseCase(chequeRepo)(
        CreateChequeParams(
          type: ChequeType.issued,
          amount: 1500000,
          dueDateEpoch: JalaliDateUtils.epochFromJalali(nearDate),
          bankName: 'بانک صادرات',
          accountId: 1,
        ),
      );

      final dashRepo = DashboardRepositoryImpl(
        accountLocalDataSource: _FakeAccountLocalDataSource(store),
        installmentLocalDataSource:
            InstallmentLocalDataSource(_SharedInstallmentDao(store)),
        recurringBillLocalDataSource:
            RecurringBillLocalDataSource(_SharedRecurringBillDao(store)),
        chequeLocalDataSource: ChequeLocalDataSource(_InMemoryChequeDao(store)),
      );
      final summary =
          (await dashRepo.getSummary() as Success<DashboardSummaryEntity>).data;

      // Overdue installments separated from nearest upcoming installments
      expect(summary.overdueCount, 1);
      expect(summary.overdueAmount, 2500000);
      expect(summary.overdueInstallments.length, 1);
      expect(summary.overdueInstallments.first.isOverdue, isTrue);

      expect(summary.upcomingInstallments.length, 1);
      expect(summary.upcomingInstallments.first.isOverdue, isFalse);
      expect(summary.upcomingInstallments.first.daysOffsetFromToday, 3);

      // Nearest cheques shows both issued and received cheques
      expect(summary.upcomingCheques.length, 2);
      expect(summary.pendingIssuedChequesCount, 1);
      expect(summary.pendingIssuedChequesAmount, 1500000);
      expect(summary.pendingReceivedChequesCount, 1);
      expect(summary.pendingReceivedChequesAmount, 4000000);

      // Portfolio & 7-day report
      expect(summary.activePlansCount, 1);
      expect(summary.totalRemainingInstallmentsDebt, 6000000);
      expect(summary.totalRemainingInstallmentsCount, 2);
      expect(summary.next7DaysCommitmentsAmount, 5000000); // 3.5M inst + 1.5M cheque
      expect(summary.next7DaysCommitmentsCount, 2);
      expect(summary.categoryDebtBreakdown.length, 1);
      expect(
        summary.categoryDebtBreakdown.first.category,
        InstallmentCategory.bankLoan,
      );
    });
  });
}
