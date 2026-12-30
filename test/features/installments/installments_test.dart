import 'package:flutter_test/flutter_test.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/installments/data/datasources/installment_dao.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/installments/data/repositories/installment_repository_impl.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';
import 'package:paapp/features/installments/domain/services/jalali_schedule_generator.dart';
import 'package:paapp/features/installments/domain/usecases/batch_update_sayadi_ids_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/cancel_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/create_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/early_settle_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/rollback_installment_payment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_amount_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_plan_usecase.dart';
import 'package:shamsi_date/shamsi_date.dart';

class _FakeAccountLocalDataSource implements AccountLocalDataSource {
  final List<Account> accounts;
  _FakeAccountLocalDataSource(this.accounts);

  @override
  Future<List<Account>> getActiveAccounts() async => accounts;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Subclasses [InstallmentDao] so the real `@transaction` methods
/// (`createPlanWithInstallments`, `payInstallmentAtomic`, `rollbackPaymentAtomic`,
/// `earlySettlePlanAtomic`, `undoEarlySettlementAtomic`, `updateInstallmentAmountAtomic`,
/// `deletePlanAndCollectReceiptsAtomic`) run end-to-end against in-memory storage.
class _InMemoryInstallmentDao extends InstallmentDao {
  int _planSeq = 0;
  int _instSeq = 0;
  int _paymentSeq = 0;
  int _txSeq = 0;
  int _guaranteeSeq = 0;
  int _attachmentSeq = 0;
  int _chequeSeq = 0;

  final Map<int, InstallmentPlan> plans = {};
  final Map<int, PlanGuarantee> guarantees = {};
  final Map<int, PlanAttachment> attachments = {};
  final Map<int, Cheque> cheques = {};
  final List<BillOccurrence> billOccurrences = [];
  final Map<int, Installment> installments = {};
  final Map<int, InstallmentPayment> payments = {};
  final Map<int, Account> accounts = {};
  final Map<int, AccountTransaction> transactions = {};

  void seedAccount(Account account) {
    accounts[account.id!] = account;
  }

  @override
  Future<List<InstallmentPlan>> getAllPlans() async {
    int rank(InstallmentPlan p) {
      if (p.status == 'CANCELLED') return 2;
      if (p.isCompleted) return 1;
      return 0;
    }

    final list = plans.values.toList()
      ..sort((a, b) {
        final comp = rank(a).compareTo(rank(b));
        if (comp != 0) return comp;
        return b.createdAt.compareTo(a.createdAt);
      });
    return list;
  }

  @override
  Future<InstallmentPlan?> getPlanById(int planId) async => plans[planId];

  @override
  Future<int> insertPlan(InstallmentPlan plan) async {
    final id = ++_planSeq;
    plans[id] = InstallmentPlan(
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
    if (plan.id != null) {
      plans[plan.id!] = plan;
    }
  }

  @override
  Future<void> deletePlanById(int planId) async {
    plans.remove(planId);
    guarantees.removeWhere((_, g) => g.planId == planId);
    attachments.removeWhere((_, a) => a.planId == planId);
    final instIds = installments.values
        .where((i) => i.planId == planId)
        .map((i) => i.id!)
        .toSet();
    for (final id in instIds) {
      installments.remove(id);
    }
    payments.removeWhere((_, p) => instIds.contains(p.installmentId));
  }

  @override
  Future<List<PlanGuarantee>> getAllGuarantees() async {
    final list = guarantees.values.toList()
      ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    return list;
  }

  @override
  Future<List<PlanGuarantee>> getGuaranteesByPlan(int planId) async {
    final list = guarantees.values.where((g) => g.planId == planId).toList()
      ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    return list;
  }

  @override
  Future<void> insertGuarantees(List<PlanGuarantee> rows) async {
    for (final row in rows) {
      final id = ++_guaranteeSeq;
      guarantees[id] = PlanGuarantee(
        id: id,
        planId: row.planId,
        guaranteeType: row.guaranteeType,
        name: row.name,
        phone: row.phone,
        amount: row.amount,
        sayadiId: row.sayadiId,
        note: row.note,
      );
    }
  }

  @override
  Future<void> deleteGuaranteesByPlan(int planId) async {
    guarantees.removeWhere((_, g) => g.planId == planId);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByPlan(int planId) async {
    final list = attachments.values.where((a) => a.planId == planId).toList()
      ..sort((a, b) {
        final cmp = b.createdAt.compareTo(a.createdAt);
        return cmp != 0 ? cmp : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  @override
  Future<PlanAttachment?> getAttachmentById(int id) async => attachments[id];

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async =>
      attachments.values.where((a) => a.filePath == filePath).toList();

  @override
  Future<int> insertAttachment(PlanAttachment attachment) async {
    final id = ++_attachmentSeq;
    attachments[id] = PlanAttachment(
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
    attachments.remove(id);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async =>
      cheques.values.where((c) => c.receiptPath == receiptPath).toList();

  @override
  Future<List<Cheque>> getChequesByInstallment(int installmentId) async =>
      cheques.values.where((c) => c.installmentId == installmentId).toList();

  @override
  Future<int> insertCheque(Cheque cheque) async {
    final id = ++_chequeSeq;
    cheques[id] = Cheque(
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
  Future<void> updateCheque(Cheque cheque) async {
    if (cheque.id != null) {
      cheques[cheque.id!] = cheque;
    }
  }

  @override
  Future<List<BillOccurrence>> getBillOccurrencesByReceiptPath(
    String receiptPath,
  ) async =>
      billOccurrences.where((b) => b.receiptPath == receiptPath).toList();

  @override
  Future<List<Installment>> getAllInstallments() async {
    final list = installments.values.toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  @override
  Future<List<Installment>> getInstallmentsByPlan(int planId) async {
    final list = installments.values.where((i) => i.planId == planId).toList()
      ..sort((a, b) => a.installmentNumber.compareTo(b.installmentNumber));
    return list;
  }

  @override
  Future<Installment?> getInstallmentById(int id) async => installments[id];

  @override
  Future<List<Installment>> getUnpaidInstallments() async {
    final list = installments.values
        .where((i) => (i.paidAmount + i.waivedAmount) < i.amount)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  @override
  Future<List<Installment>> getOverdueInstallments(int nowEpoch) async {
    final list = installments.values
        .where(
          (i) =>
              (i.paidAmount + i.waivedAmount) < i.amount &&
              i.dueDate < nowEpoch,
        )
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  @override
  Future<int> insertInstallment(Installment row) async {
    final id = ++_instSeq;
    installments[id] = Installment(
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
    for (final row in rows) {
      await insertInstallment(row);
    }
  }

  @override
  Future<void> updateInstallment(Installment installment) async {
    if (installment.id != null) {
      installments[installment.id!] = installment;
    }
  }

  @override
  Future<void> updateInstallments(List<Installment> rows) async {
    for (final row in rows) {
      if (row.id != null) {
        installments[row.id!] = row;
      }
    }
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByInstallment(
    int installmentId,
  ) async {
    final list = payments.values
        .where((p) => p.installmentId == installmentId)
        .toList()
      ..sort((a, b) {
        final cmp = b.paidDate.compareTo(a.paidDate);
        return cmp != 0 ? cmp : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByPlan(int planId) async {
    final instIds = installments.values
        .where((i) => i.planId == planId)
        .map((i) => i.id)
        .toSet();
    final list = payments.values
        .where((p) => instIds.contains(p.installmentId))
        .toList()
      ..sort((a, b) {
        final cmp = b.paidDate.compareTo(a.paidDate);
        return cmp != 0 ? cmp : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  @override
  Future<InstallmentPayment?> getPaymentById(int paymentId) async =>
      payments[paymentId];

  @override
  Future<List<InstallmentPayment>> getEarlySettlementPaymentsByPlan(
    int planId,
  ) async {
    final instIds = installments.values
        .where((i) => i.planId == planId)
        .map((i) => i.id)
        .toSet();
    return payments.values
        .where((p) => instIds.contains(p.installmentId) && p.isEarlySettlement)
        .toList();
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByReceiptPath(
    String receiptPath,
  ) async {
    return payments.values
        .where((p) => p.receiptPath == receiptPath)
        .toList();
  }

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  ) async {
    return transactions.values
        .where((t) => t.receiptPath == receiptPath)
        .toList();
  }

  @override
  Future<int> insertPayment(InstallmentPayment payment) async {
    final id = ++_paymentSeq;
    payments[id] = InstallmentPayment(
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
  Future<void> deletePaymentById(int paymentId) async {
    payments.remove(paymentId);
  }

  @override
  Future<void> deleteEarlySettlementPaymentsByPlan(int planId) async {
    final instIds = installments.values
        .where((i) => i.planId == planId)
        .map((i) => i.id)
        .toSet();
    payments.removeWhere(
      (_, p) => instIds.contains(p.installmentId) && p.isEarlySettlement,
    );
  }

  @override
  Future<Account?> getAccountById(int accountId) async => accounts[accountId];

  @override
  Future<void> updateAccountBalance(int accountId, int newBalance) async {
    final existing = accounts[accountId];
    if (existing != null) {
      accounts[accountId] = Account(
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
  }

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) async {
    final id = ++_txSeq;
    transactions[id] = AccountTransaction(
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
      transactions[txId];

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    transactions.remove(txId);
  }
}

void main() {
  group('JalaliScheduleGenerator', () {
    test('generates monthly rows with Jalali clamping and rounding delta', () {
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 12,
        installmentAmount: 833333,
        totalAmount: 10000000,
        firstDueDate: Jalali(1405, 1, 31),
        intervalType: InstallmentIntervalType.monthly,
      );

      expect(rows.length, 12);
      expect(
        JalaliDateUtils.compareJalaliDay(
          rows.first.dueJalali,
          Jalali(1405, 1, 31),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          rows[6].dueJalali,
          Jalali(1405, 7, 30),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          rows[11].dueJalali,
          Jalali(1405, 12, 29),
        ),
        0,
      );
      expect(rows.fold<int>(0, (s, r) => s + r.amount), 10000000);
      expect(rows.last.amount, 10000000 - (833333 * 11));
    });

    test('generates bimonthly and custom day-interval schedules', () {
      final bimonthly = JalaliScheduleGenerator.generate(
        totalCount: 3,
        installmentAmount: 1000000,
        firstDueDate: Jalali(1405, 1, 31),
        intervalType: InstallmentIntervalType.bimonthly,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          bimonthly[0].dueJalali,
          Jalali(1405, 1, 31),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          bimonthly[1].dueJalali,
          Jalali(1405, 3, 31),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          bimonthly[2].dueJalali,
          Jalali(1405, 5, 31),
        ),
        0,
      );

      final custom = JalaliScheduleGenerator.generate(
        totalCount: 3,
        installmentAmount: 500000,
        firstDueDate: Jalali(1405, 2, 1),
        intervalType: InstallmentIntervalType.custom,
        customIntervalDays: 15,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          custom[0].dueJalali,
          Jalali(1405, 2, 1),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          custom[1].dueJalali,
          Jalali(1405, 2, 16),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          custom[2].dueJalali,
          Jalali(1405, 2, 31),
        ),
        0,
      );
    });
  });

  group('InstallmentEntity & InstallmentPlanSummaryEntity', () {
    test('computes all 5 dynamic statuses and penalty accurately', () {
      final today = Jalali(1405, 3, 15);
      final dueTodayEpoch = JalaliDateUtils.epochFromJalali(today);
      final pastDueEpoch = JalaliDateUtils.epochFromJalali(Jalali(1405, 3, 5));
      final futureDueEpoch =
          JalaliDateUtils.epochFromJalali(Jalali(1405, 3, 25));

      final paid = InstallmentEntity(
        id: 1,
        planId: 1,
        installmentNumber: 1,
        amount: 1000000,
        paidAmount: 1000000,
        dueDate: pastDueEpoch,
      );
      expect(paid.statusAt(today), InstallmentStatus.paid);
      expect(paid.overdueDaysAt(today), 0);

      final overdue = InstallmentEntity(
        id: 2,
        planId: 1,
        installmentNumber: 2,
        amount: 1000000,
        paidAmount: 200000,
        dueDate: pastDueEpoch,
      );
      expect(overdue.statusAt(today), InstallmentStatus.overdue);
      expect(overdue.remainingAmount, 800000);
      expect(overdue.overdueDaysAt(today), 10);
      // floor(800000 * 0.24 * (10 / 365)) = floor(5260.27) = 5260
      expect(overdue.estimatedPenaltyAt(today, 24), 5260);

      final partial = InstallmentEntity(
        id: 3,
        planId: 1,
        installmentNumber: 3,
        amount: 1000000,
        paidAmount: 400000,
        dueDate: futureDueEpoch,
      );
      expect(partial.statusAt(today), InstallmentStatus.partiallyPaid);

      final dueToday = InstallmentEntity(
        id: 4,
        planId: 1,
        installmentNumber: 4,
        amount: 1000000,
        dueDate: dueTodayEpoch,
      );
      expect(dueToday.statusAt(today), InstallmentStatus.dueToday);

      final upcoming = InstallmentEntity(
        id: 5,
        planId: 1,
        installmentNumber: 5,
        amount: 1000000,
        dueDate: futureDueEpoch,
      );
      expect(upcoming.statusAt(today), InstallmentStatus.upcoming);
    });
  });

  group('InstallmentRepositoryImpl + Atomic DAO Transactions', () {
    late _InMemoryInstallmentDao dao;
    late InstallmentRepositoryImpl repository;

    setUp(() {
      dao = _InMemoryInstallmentDao();
      dao.seedAccount(
        const Account(
          id: 1,
          name: 'حساب اصلی ملت',
          initialBalance: 20000000,
          currentBalance: 20000000,
          colorHex: '#1E88E5',
        ),
      );
      dao.seedAccount(
        const Account(
          id: 2,
          name: 'حساب دوم سامان',
          initialBalance: 5000000,
          currentBalance: 5000000,
          colorHex: '#43A047',
        ),
      );
      repository = InstallmentRepositoryImpl(InstallmentLocalDataSource(dao));
    });

    Future<int> seedBankLoanPlan() async {
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 3,
        installmentAmount: 2000000,
        firstDueDate: Jalali(1405, 1, 15),
        intervalType: InstallmentIntervalType.monthly,
      );
      final res = await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          title: 'وام ازدواج',
          providerName: 'بانک ملت',
          totalAmount: 6000000,
          totalCount: 3,
          guaranteeType: GuaranteeType.guarantor,
          guarantorName: 'علی رضایی',
          referenceCode: 'LN-405-01',
          penaltyRate: 18,
          scheduleRows: rows,
        ),
      );
      expect(res, isA<Success<int>>());
      return (res as Success<int>).data;
    }

    test('multi-account partial payments and single-payment atomic rollback',
        () async {
      final planId = await seedBankLoanPlan();
      final detail0 = await repository.getPlanDetail(planId);
      final firstInstId =
          (detail0 as Success<InstallmentPlanSummaryEntity>)
              .data
              .installments
              .first
              .id!;

      final payDate = JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 15));

      // Partial payment #1 from Account 1 (1,200,000)
      final p1Res = await repository.payInstallment(
        PayInstallmentParams(
          installmentId: firstInstId,
          amount: 1200000,
          paidDateEpoch: payDate,
          accountId: 1,
          trackingCode: 'TR-1',
          receiptPath: '/tmp/receipt_1.webp',
        ),
      );
      expect(p1Res, isA<Success<int>>());
      final payment1Id = (p1Res as Success<int>).data;

      // Partial payment #2 from Account 2 (800,000) -> completes installment #1
      final p2Res = await repository.payInstallment(
        PayInstallmentParams(
          installmentId: firstInstId,
          amount: 800000,
          paidDateEpoch: payDate,
          accountId: 2,
          trackingCode: 'TR-2',
        ),
      );
      expect(p2Res, isA<Success<int>>());
      final payment2Id = (p2Res as Success<int>).data;

      expect(dao.accounts[1]!.currentBalance, 18800000);
      expect(dao.accounts[2]!.currentBalance, 4200000);

      final afterTwoPayments = await repository.getPlanDetail(planId);
      final summary1 =
          (afterTwoPayments as Success<InstallmentPlanSummaryEntity>).data;
      expect(summary1.paidCount, 1);
      expect(summary1.totalPaid, 2000000);
      expect(summary1.receiptCount, 1);

      // Rollback ONLY payment #2
      final rollbackRes =
          await RollbackInstallmentPaymentUseCase(repository)(payment2Id);
      expect(rollbackRes, isA<Success<String?>>());
      expect(dao.accounts[2]!.currentBalance, 5000000);
      expect(dao.accounts[1]!.currentBalance, 18800000);

      final afterRollback = await repository.getPlanDetail(planId);
      final summary2 =
          (afterRollback as Success<InstallmentPlanSummaryEntity>).data;
      expect(summary2.paidCount, 0);
      expect(summary2.totalPaid, 1200000);
      expect(summary2.installments.first.remainingAmount, 800000);

      // Rollback payment #1 returns receiptPath and clears balance
      final rollback1 =
          await RollbackInstallmentPaymentUseCase(repository)(payment1Id);
      expect((rollback1 as Success<String?>).data, '/tmp/receipt_1.webp');
      expect(dao.accounts[1]!.currentBalance, 20000000);
      expect(dao.transactions, isEmpty);
    });

    test('early settlement with discount and undo restores state atomically',
        () async {
      final planId = await seedBankLoanPlan();
      final detail0 = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      final firstInstId = detail0.installments.first.id!;
      final payDate = JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 15));

      // Pay installment #1 normally
      await repository.payInstallment(
        PayInstallmentParams(
          installmentId: firstInstId,
          amount: 2000000,
          paidDateEpoch: payDate,
          accountId: 1,
        ),
      );
      expect(dao.accounts[1]!.currentBalance, 18000000);

      // Early settle remaining 4,000,000 with 500,000 discount -> 3,500,000 paid
      final settleRes = await EarlySettlePlanUseCase(repository)(
        EarlySettlePlanParams(
          planId: planId,
          discountAmount: 500000,
          paidDateEpoch: payDate,
          accountId: 1,
          trackingCode: 'EARLY-1',
        ),
      );
      expect(settleRes, isA<Success<void>>());
      expect(dao.accounts[1]!.currentBalance, 14500000);

      final settledSummary = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(settledSummary.isAllSettled, isTrue);
      expect(settledSummary.hasEarlySettlement, isTrue);
      expect(settledSummary.totalWaived, 500000);
      expect(settledSummary.totalPaid, 5500000);
      expect(settledSummary.totalRemaining, 0);
      // Waiver applies from the last installment backwards
      expect(settledSummary.installments.last.waivedAmount, 500000);

      // Undo early settlement -> restores account balance and preserves normal payment #1
      final undoRes = await repository.undoEarlySettlement(planId);
      expect(undoRes, isA<Success<void>>());
      expect(dao.accounts[1]!.currentBalance, 18000000);

      final undoneSummary = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(undoneSummary.isAllSettled, isFalse);
      expect(undoneSummary.hasEarlySettlement, isFalse);
      expect(undoneSummary.totalWaived, 0);
      expect(undoneSummary.totalPaid, 2000000);
      expect(undoneSummary.totalRemaining, 4000000);
    });

    test('single and bulk installment amount update recalculates plan total',
        () async {
      final planId = await seedBankLoanPlan();
      final detail0 = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      final secondInstId = detail0.installments[1].id!;

      final updateRes = await UpdateInstallmentAmountUseCase(repository)(
        UpdateInstallmentAmountParams(
          installmentId: secondInstId,
          newAmount: 2500000,
          applyToFollowingUnpaid: true,
          note: 'افزایش مبلغ اقساط باقیمانده',
        ),
      );
      expect(updateRes, isA<Success<void>>());

      final updated = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(updated.installments[0].amount, 2000000);
      expect(updated.installments[1].amount, 2500000);
      expect(updated.installments[2].amount, 2500000);
      expect(updated.plan.totalAmount, 7000000);
    });

    test('deletePlan collects unreferenced receipt paths', () async {
      final planId = await seedBankLoanPlan();
      final detail0 = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      await repository.payInstallment(
        PayInstallmentParams(
          installmentId: detail0.installments.first.id!,
          amount: 1000000,
          paidDateEpoch: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 15)),
          receiptPath: '/tmp/orphan_receipt.webp',
        ),
      );

      final deleted = await repository.deletePlan(planId);
      expect(deleted, isA<Success<List<String>>>());
      expect((deleted as Success<List<String>>).data, ['/tmp/orphan_receipt.webp']);
      expect(dao.plans, isEmpty);
      expect(dao.installments, isEmpty);
      expect(dao.payments, isEmpty);
    });

    test(
        'createPlan with 15 initialPaidCount out of 25 marks 15 settled, 10 open, and creates history without touching accounts',
        () async {
      final nextUnpaidAnchor = Jalali(1405, 11, 5);
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 25,
        installmentAmount: 5000000,
        firstDueDate: nextUnpaidAnchor,
        intervalType: InstallmentIntervalType.monthly,
        initialPaidCount: 15,
        anchorDateIsFirstUnpaid: true,
      );

      expect(rows.length, 25);
      expect(rows.where((r) => r.isInitiallyPaid).length, 15);
      expect(rows.where((r) => !r.isInitiallyPaid).length, 10);
      // Installment #16 (index 15) should land exactly on nextUnpaidAnchor
      expect(
        JalaliDateUtils.compareJalaliDay(rows[15].dueJalali, nextUnpaidAnchor),
        0,
      );
      // Installment #15 (index 14) should be 1 month earlier
      expect(
        JalaliDateUtils.compareJalaliDay(
          rows[14].dueJalali,
          Jalali(1405, 10, 5),
        ),
        0,
      );

      final balanceBefore = dao.accounts[1]!.currentBalance;

      final createRes = await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          title: 'وام ۲۵ ماهه با ۱۵ قسط پرداختی',
          providerName: 'بانک ملت',
          totalAmount: 125000000,
          totalCount: 25,
          initialPaidCount: 15,
          scheduleRows: rows,
        ),
      );
      expect(createRes, isA<Success<int>>());
      final planId = (createRes as Success<int>).data;

      // No account balance should change for pre-existing payments
      expect(dao.accounts[1]!.currentBalance, balanceBefore);

      final detail = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(detail.paidCount, 15);
      expect(detail.totalCount, 25);
      expect(detail.totalPaid, 75000000);
      expect(detail.totalRemaining, 50000000);
      expect(detail.nextOpenInstallment?.installmentNumber, 16);
      expect(detail.isAllSettled, isFalse);

      // Separate InstallmentPayment rows exist for the 15 pre-paid installments
      final planPayments = dao.payments.values
          .where((p) => detail.installments.any((i) => i.id == p.installmentId))
          .toList();
      expect(planPayments.length, 15);
      expect(planPayments.every((p) => p.linkedAccountTxId == null), isTrue);
    });

    test('CreateInstallmentPlanUseCase rejects invalid initialPaidCount',
        () async {
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 10,
        installmentAmount: 1000000,
        firstDueDate: Jalali(1405, 10, 1),
        intervalType: InstallmentIntervalType.monthly,
      );

      final tooMany = await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          title: 'تست خطا',
          providerName: 'بانک ملی',
          totalAmount: 10000000,
          totalCount: 10,
          initialPaidCount: 11,
          scheduleRows: rows,
        ),
      );
      expect(tooMany, isA<Err<int>>());
      expect((tooMany as Err<int>).failure, isA<ValidationFailure>());
    });

    test(
        'InstallmentPlanSanitizer enforces per-type rules, HOME_FUND migration, and Sayadi validation',
        () {
      expect(
        InstallmentCategory.fromCode('HOME_FUND'),
        InstallmentCategory.personalInstallment,
      );

      // Bank loan ignores downPayment and personId
      final bankRows = JalaliScheduleGenerator.generate(
        totalCount: 2,
        installmentAmount: 1000000,
        firstDueDate: Jalali(1405, 2, 1),
        intervalType: InstallmentIntervalType.monthly,
      );
      final sanitizedBank = InstallmentPlanSanitizer.sanitizeCreateParams(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          subType: InstallmentSubType.bankGeneral,
          paymentMethod: InstallmentPaymentMethod.autoDebit,
          title: 'وام بانک',
          providerName: 'بانک ملت',
          personId: 9,
          downPayment: 500000,
          referenceCode: 'REF-1',
          guarantees: const [
            PlanGuaranteeEntity(
              guaranteeType: GuaranteeType.guarantor,
              name: 'ضامن ۱',
            ),
          ],
          scheduleRows: bankRows,
          totalAmount: 2000000,
          totalCount: 2,
        ),
      );
      expect(sanitizedBank.downPayment, isNull);
      expect(sanitizedBank.personId, isNull);
      expect(sanitizedBank.referenceCode, 'REF-1');
      expect(sanitizedBank.guarantees.length, 1);

      // Store BNPL clears guarantees, referenceCode, penaltyRate, interestRate
      final sanitizedStore = InstallmentPlanSanitizer.sanitizeCreateParams(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.storeBnpl,
          subType: InstallmentSubType.storeCheque,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'لپ‌تاپ',
          providerName: 'فروشگاه',
          downPayment: 2000000,
          interestRate: 24,
          penaltyRate: 18,
          referenceCode: 'FAC-1',
          guarantees: const [
            PlanGuaranteeEntity(
              guaranteeType: GuaranteeType.promissoryNote,
            ),
          ],
          scheduleRows: bankRows,
          totalAmount: 2000000,
          totalCount: 2,
        ),
      );
      expect(sanitizedStore.downPayment, 2000000);
      expect(sanitizedStore.guarantees, isEmpty);
      expect(sanitizedStore.referenceCode, isNull);
      expect(sanitizedStore.penaltyRate, isNull);
      expect(sanitizedStore.interestRate, isNull);

      // Sayadi normalization & duplicate detection
      expect(
        InstallmentPlanSanitizer.normalizeSayadiId('۱۲۳۴۵۶۷۸۹۰۱۲۳۴۵۶'),
        '1234567890123456',
      );
      expect(
        InstallmentPlanSanitizer.validateSayadiList(const ['12345']),
        isNotNull,
      );
      expect(
        InstallmentPlanSanitizer.validateSayadiList(
          const ['1234567890123456', '1234567890123456'],
        ),
        isNotNull,
      );
      expect(
        InstallmentPlanSanitizer.validateSayadiList(
          const ['1234567890123456', '6543210987654321'],
        ),
        isNull,
      );
    });

    test(
        'Serial cheques, multi-guarantees, metadata edit, and cancel/restore work end-to-end',
        () async {
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 3,
        installmentAmount: 3000000,
        firstDueDate: Jalali(1405, 4, 1),
        intervalType: InstallmentIntervalType.monthly,
        sayadiByInstallmentNumber: const {
          1: '۱۱۱۱۱۱۱۱۱۱۱۱۱۱۱۱',
          2: '2222222222222222',
        },
      );

      final createRes = await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.storeBnpl,
          subType: InstallmentSubType.storeCheque,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'خرید گوشی چکی',
          providerName: 'فروشگاه پارس',
          principalAmount: 10000000,
          downPayment: 2000000,
          upfrontFee: 500000,
          totalAmount: 9000000,
          totalCount: 3,
          guarantees: const [
            PlanGuaranteeEntity(
              guaranteeType: GuaranteeType.guarantor,
              name: 'نباید ذخیره شود',
            ),
          ],
          scheduleRows: rows,
        ),
      );
      expect(createRes, isA<Success<int>>());
      final planId = (createRes as Success<int>).data;

      var detail = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      // Store BNPL sanitizer stripped unsupported guarantees
      expect(detail.plan.effectiveGuarantees, isEmpty);
      expect(detail.registeredSayadiCount, 2);
      expect(detail.openMissingSayadiCount, 1);
      expect(detail.plan.realFinancingCost, 1500000);
      expect(detail.installments[0].chequeSayadiId, '1111111111111111');

      // Complete 3rd cheque Sayadi via BatchUpdateSayadiIdsUseCase
      final thirdInstId = detail.installments[2].id!;
      final dupErr = await BatchUpdateSayadiIdsUseCase(repository)(
        planId: planId,
        sayadiByInstallmentId: {thirdInstId: '1111111111111111'},
      );
      expect(dupErr, isA<Err<void>>());

      final batchOk = await BatchUpdateSayadiIdsUseCase(repository)(
        planId: planId,
        sayadiByInstallmentId: {thirdInstId: '۳۳۳۳۳۳۳۳۳۳۳۳۳۳۳۳'},
      );
      expect(batchOk, isA<Success<void>>());

      detail = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(detail.registeredSayadiCount, 3);
      expect(detail.openMissingSayadiCount, 0);
      expect(detail.installments[2].chequeSayadiId, '3333333333333333');

      // Update plan metadata to Leasing (nonBank) with 2 guarantees
      final updateMetaRes = await UpdateInstallmentPlanUseCase(repository)(
        UpdateInstallmentPlanParams(
          planId: planId,
          category: InstallmentCategory.personalInstallment,
          subType: InstallmentSubType.leasing,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'لیزینگ گوشی',
          providerName: 'شرکت لیزینگ',
          principalAmount: 10000000,
          downPayment: 2000000,
          referenceCode: 'LS-99',
          guarantees: const [
            PlanGuaranteeEntity(
              guaranteeType: GuaranteeType.guarantor,
              name: 'ضامن اول',
            ),
            PlanGuaranteeEntity(
              guaranteeType: GuaranteeType.promissoryNote,
              amount: 12000000,
            ),
          ],
          note: 'تغییر نوع به لیزینگ',
        ),
      );
      expect(updateMetaRes, isA<Success<void>>());

      detail = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(detail.plan.effectiveSubType, InstallmentSubType.leasing);
      expect(detail.plan.effectiveGuarantees.length, 2);
      expect(detail.plan.referenceCode, 'LS-99');

      // Cancel & restore plan
      final cancelRes = await CancelInstallmentPlanUseCase(repository)(
        planId: planId,
        cancelled: true,
      );
      expect(cancelRes, isA<Success<void>>());
      detail = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(detail.plan.isCancelled, isTrue);
      expect(detail.totalRemaining, 0);

      final restoreRes = await CancelInstallmentPlanUseCase(repository)(
        planId: planId,
        cancelled: false,
      );
      expect(restoreRes, isA<Success<void>>());
      detail = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      expect(detail.plan.isCancelled, isFalse);
      expect(detail.totalRemaining, 9000000);
    });

    test(
        'DashboardRepositoryImpl excludes SALARY_DEDUCTION and CANCELLED plans from safeToSpend',
        () async {
      final today = JalaliDateUtils.todayJalali();
      final todayEpoch = JalaliDateUtils.epochFromJalali(today);

      // 1) Normal Auto-Debit loan due today: 1,000,000 (should reduce safeToSpend)
      await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          subType: InstallmentSubType.bankGeneral,
          paymentMethod: InstallmentPaymentMethod.autoDebit,
          title: 'وام عادی',
          providerName: 'بانک ملت',
          totalAmount: 1000000,
          totalCount: 1,
          scheduleRows: JalaliScheduleGenerator.generate(
            totalCount: 1,
            installmentAmount: 1000000,
            firstDueDate: today,
            intervalType: InstallmentIntervalType.monthly,
          ),
        ),
      );

      // 2) Salary deduction loan due today: 2,000,000 (must NOT reduce safeToSpend)
      await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.personalInstallment,
          subType: InstallmentSubType.employerFund,
          paymentMethod: InstallmentPaymentMethod.salaryDeduction,
          title: 'وام کسر از حقوق',
          providerName: 'صندوق اداره',
          totalAmount: 2000000,
          totalCount: 1,
          scheduleRows: JalaliScheduleGenerator.generate(
            totalCount: 1,
            installmentAmount: 2000000,
            firstDueDate: today,
            intervalType: InstallmentIntervalType.monthly,
          ),
        ),
      );

      // 3) Cancelled overdue plan: 4,000,000 (must NOT affect safeToSpend or overdue)
      final cancelledRes = await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.storeBnpl,
          subType: InstallmentSubType.storeCheque,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'خرید مرجوعی',
          providerName: 'فروشگاه',
          totalAmount: 4000000,
          totalCount: 1,
          scheduleRows: JalaliScheduleGenerator.generate(
            totalCount: 1,
            installmentAmount: 4000000,
            firstDueDate: JalaliDateUtils.addDays(today, -5),
            intervalType: InstallmentIntervalType.monthly,
          ),
        ),
      );
      final cancelledId = (cancelledRes as Success<int>).data;
      await CancelInstallmentPlanUseCase(repository)(
        planId: cancelledId,
        cancelled: true,
      );

      final dashRepo = DashboardRepositoryImpl(
        accountLocalDataSource: _FakeAccountLocalDataSource([
          const Account(
            id: 1,
            name: 'حساب ملت',
            initialBalance: 10000000,
            currentBalance: 10000000,
            colorHex: '#1E88E5',
            includeInTotal: true,
          ),
        ]),
        installmentLocalDataSource: InstallmentLocalDataSource(dao),
      );

      final summaryRes = await dashRepo.getSummary();
      expect(summaryRes, isA<Success<DashboardSummaryEntity>>());
      final dash = (summaryRes as Success<DashboardSummaryEntity>).data;

      expect(dash.totalBalance, 10000000);
      // Only the 1,000,000 auto-debit installment is subtracted
      expect(dash.monthlyObligations, 1000000);
      expect(dash.safeToSpend, 9000000);
      // Cancelled overdue plan must not appear in overdueCount/overdueAmount
      expect(dash.overdueCount, 0);
      expect(dash.overdueAmount, 0);
      expect(
        dash.upcomingInstallments.any((e) => e.planId == cancelledId),
        isFalse,
      );
      expect(
        dash.upcomingInstallments
            .any((e) => e.dueDateEpoch == todayEpoch && e.planTitle == 'وام عادی'),
        isTrue,
      );
    });

    test(
        'UpdateInstallmentPlanUseCase reschedules unpaid due dates, preserves paid rows, and syncs PENDING cheques',
        () async {
      final firstDue = Jalali(1404, 1, 31); // 31 Farvardin
      final rows = JalaliScheduleGenerator.generate(
        totalCount: 4,
        installmentAmount: 1000000,
        firstDueDate: firstDue,
        intervalType: InstallmentIntervalType.monthly,
        initialPaidCount: 1, // #1 paid, #2..#4 unpaid
      );

      final createRes = await CreateInstallmentPlanUseCase(repository)(
        CreateInstallmentPlanParams(
          category: InstallmentCategory.bankLoan,
          subType: InstallmentSubType.bankGeneral,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'وام تغییر سررسید',
          providerName: 'بانک ملی',
          totalAmount: 4000000,
          totalCount: 4,
          initialPaidCount: 1,
          intervalType: InstallmentIntervalType.monthly,
          autoCreateCheques: true,
          scheduleRows: rows,
        ),
      );
      final planId = (createRes as Success<int>).data;

      final before = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      final paidDueBefore = before.installments[0].dueDate;
      final secondInstId = before.installments[1].id!;

      // Move next open installment (#2) to 1404/06/31 -> #3 should be 1404/07/30 (clamped), #4 -> 1404/08/30
      final newOpenDue = Jalali(1404, 6, 31);
      final newOpenDueEpoch = JalaliDateUtils.epochFromJalali(newOpenDue);

      final updateRes = await UpdateInstallmentPlanUseCase(repository)(
        UpdateInstallmentPlanParams(
          planId: planId,
          category: InstallmentCategory.bankLoan,
          subType: InstallmentSubType.bankGeneral,
          paymentMethod: InstallmentPaymentMethod.cheque,
          title: 'وام تغییر سررسید',
          providerName: 'بانک ملی',
          rescheduleFirstOpenDueDateEpoch: newOpenDueEpoch,
        ),
      );
      expect(updateRes, isA<Success<void>>());

      final after = (await repository.getPlanDetail(planId)
              as Success<InstallmentPlanSummaryEntity>)
          .data;
      // Paid installment #1 MUST remain untouched
      expect(after.installments[0].dueDate, paidDueBefore);
      // Unpaid installments #2, #3, #4 shifted with Jalali month-end clamping (normalized to 12:00 local)
      expect(
        JalaliDateUtils.compareJalaliDay(
          JalaliDateUtils.jalaliFromEpoch(after.installments[1].dueDate),
          Jalali(1404, 6, 31),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          JalaliDateUtils.jalaliFromEpoch(after.installments[2].dueDate),
          Jalali(1404, 7, 30),
        ),
        0,
      );
      expect(
        JalaliDateUtils.compareJalaliDay(
          JalaliDateUtils.jalaliFromEpoch(after.installments[3].dueDate),
          Jalali(1404, 8, 30),
        ),
        0,
      );
      // Linked PENDING cheque for installment #2 synced atomically
      final cheques = await dao.getChequesByInstallment(secondInstId);
      expect(cheques.length, 1);
      expect(
        JalaliDateUtils.compareJalaliDay(
          JalaliDateUtils.jalaliFromEpoch(cheques.first.dueDate),
          Jalali(1404, 6, 31),
        ),
        0,
      );
    });
  });
}
