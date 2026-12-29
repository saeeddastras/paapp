import 'package:flutter_test/flutter_test.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_dao.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';
import 'package:paapp/features/recurring_bills/data/repositories/recurring_bill_repository_impl.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/services/bill_occurrence_generator.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/create_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/generate_bill_occurrences_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/pay_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/renew_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/rollback_bill_occurrence_payment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/skip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/unskip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_bill_occurrence_amount_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_recurring_bill_usecase.dart';
import 'package:shamsi_date/shamsi_date.dart';

class _FakeAccountLocalDataSource implements AccountLocalDataSource {
  final List<Account> accounts;
  _FakeAccountLocalDataSource(this.accounts);

  @override
  Future<List<Account>> getActiveAccounts() async => accounts;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInstallmentLocalDataSource implements InstallmentLocalDataSource {
  final List<InstallmentPlan> plans = const [];
  final List<Installment> unpaid = const [];

  @override
  Future<List<InstallmentPlan>> getAllPlans() async => plans;

  @override
  Future<List<Installment>> getUnpaidInstallments() async => unpaid;

  @override
  Future<List<Installment>> getAllInstallments() async => unpaid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Subclasses [RecurringBillDao] so real `@transaction` methods run against
/// in-memory storage, including unique `(bill_id, period_key)` conflict ignore
/// and cross-table orphan receipt checks.
class _InMemoryRecurringBillDao extends RecurringBillDao {
  int _billSeq = 0;
  int _occSeq = 0;
  int _catSeq = 0;
  int _txSeq = 0;
  int _attachmentSeq = 0;

  final Map<int, RecurringBill> bills = {};
  final Map<int, BillOccurrence> occurrences = {};
  final Map<int, Category> categories = {};
  final Map<int, Account> accounts = {};
  final Map<int, AccountTransaction> transactions = {};
  final Map<int, PlanAttachment> attachments = {};
  final List<Cheque> cheques = [];
  final List<InstallmentPayment> installmentPayments = [];

  void seedAccount(Account account) {
    accounts[account.id!] = account;
  }

  @override
  Future<List<RecurringBill>> getAllBills() async {
    final list = bills.values.toList()
      ..sort((a, b) {
        final activeCmp = (b.isActive ? 1 : 0).compareTo(a.isActive ? 1 : 0);
        if (activeCmp != 0) return activeCmp;
        return b.createdAt.compareTo(a.createdAt);
      });
    return list;
  }

  @override
  Future<List<RecurringBill>> getActiveBills() async {
    final list = bills.values.where((b) => b.isActive).toList()
      ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return list;
  }

  @override
  Future<RecurringBill?> getBillById(int billId) async => bills[billId];

  @override
  Future<int> insertBill(RecurringBill bill) async {
    final id = ++_billSeq;
    bills[id] = RecurringBill(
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
    if (bill.id != null) bills[bill.id!] = bill;
  }

  @override
  Future<void> deleteBillById(int billId) async {
    bills.remove(billId);
    occurrences.removeWhere((_, occ) => occ.billId == billId);
    attachments.removeWhere((_, a) => a.billId == billId);
  }

  @override
  Future<List<BillOccurrence>> getAllOccurrences() async {
    final list = occurrences.values.toList()
      ..sort((a, b) {
        final d = b.dueDate.compareTo(a.dueDate);
        if (d != 0) return d;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  @override
  Future<List<BillOccurrence>> getOccurrencesByBill(int billId) async {
    final list = occurrences.values.where((o) => o.billId == billId).toList()
      ..sort((a, b) {
        final d = b.dueDate.compareTo(a.dueDate);
        if (d != 0) return d;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  @override
  Future<BillOccurrence?> getOccurrenceById(int id) async => occurrences[id];

  @override
  Future<List<BillOccurrence>> getPendingOccurrencesUpTo(int maxDueEpoch) async {
    final list = occurrences.values
        .where((o) => o.status == 'PENDING' && o.dueDate <= maxDueEpoch)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
    String receiptPath,
  ) async =>
      occurrences.values.where((o) => o.receiptPath == receiptPath).toList();

  @override
  Future<int> insertOccurrenceIgnore(BillOccurrence occurrence) async {
    final duplicate = occurrences.values.any(
      (o) => o.billId == occurrence.billId && o.periodKey == occurrence.periodKey,
    );
    if (duplicate) return 0;
    final id = ++_occSeq;
    occurrences[id] = BillOccurrence(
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
  Future<void> insertOccurrencesIgnore(List<BillOccurrence> items) async {
    for (final occ in items) {
      await insertOccurrenceIgnore(occ);
    }
  }

  @override
  Future<void> updateOccurrence(BillOccurrence occurrence) async {
    if (occurrence.id != null) occurrences[occurrence.id!] = occurrence;
  }

  @override
  Future<void> updateOccurrences(List<BillOccurrence> items) async {
    for (final occ in items) {
      await updateOccurrence(occ);
    }
  }

  @override
  Future<List<Category>> getExpenseCategories() async {
    final list = categories.values.where((c) => c.type == 'EXPENSE').toList()
      ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    return list;
  }

  @override
  Future<int> insertCategory(Category category) async {
    final id = ++_catSeq;
    categories[id] = Category(
      id: id,
      name: category.name,
      type: category.type,
      iconName: category.iconName,
      colorHex: category.colorHex,
    );
    return id;
  }

  @override
  Future<Account?> getAccountById(int accountId) async => accounts[accountId];

  @override
  Future<void> updateAccountBalance(int accountId, int newBalance) async {
    final acc = accounts[accountId];
    if (acc == null) return;
    accounts[accountId] = Account(
      id: acc.id,
      name: acc.name,
      cardNumber: acc.cardNumber,
      initialBalance: acc.initialBalance,
      currentBalance: newBalance,
      colorHex: acc.colorHex,
      includeInTotal: acc.includeInTotal,
      isArchived: acc.isArchived,
      isManual: acc.isManual,
      syncFromSms: acc.syncFromSms,
      sortOrder: acc.sortOrder,
      bankKey: acc.bankKey,
      accountIdentifier: acc.accountIdentifier,
      lastSmsSyncEpoch: acc.lastSmsSyncEpoch,
    );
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

  @override
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
    String receiptPath,
  ) async =>
      installmentPayments.where((p) => p.receiptPath == receiptPath).toList();

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
    String receiptPath,
  ) async =>
      transactions.values.where((t) => t.receiptPath == receiptPath).toList();

  @override
  Future<List<PlanAttachment>> getAttachmentsByBill(int billId) async {
    final list = attachments.values.where((a) => a.billId == billId).toList()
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
      cheques.where((c) => c.receiptPath == receiptPath).toList();
}

void main() {
  group('BillOccurrenceGenerator (Jalali cycles, clamping, seasonal mask)', () {
    test('MONTHLY day 31 clamps cleanly across 31/30/29-day months and leap Esfand', () {
      // 1403 is a leap Jalali year (Esfand has 30 days), 1404 is non-leap (29 days)
      final startEpoch = JalaliDateUtils.epochFromJalali(Jalali(1403, 6, 31));
      final bill = RecurringBillEntity(
        id: 1,
        title: 'اجاره خانه',
        billKind: RecurringBillKind.housing,
        defaultAmount: 20000000,
        billingCycle: BillingCycle.monthly,
        dueDayOfMonth: 31,
        startDate: startEpoch,
        createdAt: startEpoch,
      );

      final generated = BillOccurrenceGenerator.generateForMonthRange(
        bills: [bill],
        existingOccurrences: const [],
        fromMonth: Jalali(1403, 6, 1),
        monthCount: 9, // 1403-06 through 1404-02
      );

      final byPeriod = {for (final o in generated) o.periodKey: o};
      expect(byPeriod.keys, [
        '1403-06',
        '1403-07',
        '1403-08',
        '1403-09',
        '1403-10',
        '1403-11',
        '1403-12',
        '1404-01',
        '1404-02',
      ]);
      expect(byPeriod['1403-06']!.dueJalali.day, 31);
      expect(byPeriod['1403-07']!.dueJalali.day, 30);
      expect(byPeriod['1403-12']!.dueJalali.day, 30); // 1403 leap Esfand
      expect(byPeriod['1404-01']!.dueJalali.day, 31); // restored to 31

      // Non-leap 1404 Esfand clamps to 29
      final esfand1404 = BillOccurrenceGenerator.generateForMonth(
        bills: [bill],
        existingOccurrences: const [],
        targetMonth: Jalali(1404, 12, 1),
      );
      expect(esfand1404.length, 1);
      expect(esfand1404.first.dueJalali.day, 29);
    });

    test('BIMONTHLY, QUARTERLY, SEMIANNUAL, YEARLY step strictly from startDate', () {
      final start = Jalali(1405, 1, 10);
      final startEpoch = JalaliDateUtils.epochFromJalali(start);

      List<String> periodsFor(BillingCycle cycle) {
        final bill = RecurringBillEntity(
          id: 1,
          title: 'دوره‌ای',
          defaultAmount: 1000000,
          billingCycle: cycle,
          dueDayOfMonth: 10,
          startDate: startEpoch,
          createdAt: startEpoch,
        );
        return BillOccurrenceGenerator.generateForMonthRange(
          bills: [bill],
          existingOccurrences: const [],
          fromMonth: Jalali(1405, 1, 1),
          monthCount: 13,
        ).map((e) => e.periodKey).toList();
      }

      expect(
        periodsFor(BillingCycle.bimonthly),
        ['1405-01', '1405-03', '1405-05', '1405-07', '1405-09', '1405-11', '1406-01'],
      );
      expect(
        periodsFor(BillingCycle.quarterly),
        ['1405-01', '1405-04', '1405-07', '1405-10', '1406-01'],
      );
      expect(
        periodsFor(BillingCycle.semiannual),
        ['1405-01', '1405-07', '1406-01'],
      );
      expect(
        periodsFor(BillingCycle.yearly),
        ['1405-01', '1406-01'],
      );
    });

    test('activeMonthsMask skips inactive summer months and respects endDate', () {
      // School shuttle active Farvardin..Khordad & Mehr..Esfand; skips Tir/Mordad/Shahrivar (4,5,6)
      final mask = RecurringBillEntity.buildMonthsMask([1, 2, 3, 7, 8, 9, 10, 11, 12]);
      final bill = RecurringBillEntity(
        id: 2,
        title: 'سرویس مدرسه',
        billKind: RecurringBillKind.educationCommute,
        defaultAmount: 3500000,
        billingCycle: BillingCycle.monthly,
        dueDayOfMonth: 5,
        activeMonthsMask: mask,
        startDate: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 1)),
        endDate: JalaliDateUtils.epochFromJalali(Jalali(1405, 9, 20)),
        createdAt: 1,
      );

      final existingJan = BillOccurrenceEntity(
        id: 99,
        billId: 2,
        periodKey: '1405-01',
        dueDate: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 5)),
        expectedAmount: 3500000,
        status: BillOccurrenceStatus.pending,
      );

      final generated = BillOccurrenceGenerator.generateForMonthRange(
        bills: [bill],
        existingOccurrences: [existingJan], // idempotent skip
        fromMonth: Jalali(1405, 1, 1),
        monthCount: 12,
      );

      expect(
        generated.map((e) => e.periodKey).toList(),
        ['1405-02', '1405-03', '1405-07', '1405-08', '1405-09'],
      );
    });
  });

  group('Variable Bill Historical & Seasonal Estimation', () {
    test('prefers same Jalali month prior year, otherwise averages last 3 paid occurrences', () {
      final bill = RecurringBillEntity(
        id: 1,
        title: 'قبض برق',
        billKind: RecurringBillKind.utility,
        defaultAmount: 400000,
        isVariableAmount: true,
        billingCycle: BillingCycle.monthly,
        dueDayOfMonth: 15,
        startDate: JalaliDateUtils.epochFromJalali(Jalali(1404, 1, 15)),
        createdAt: 1,
      );
      final summary = RecurringBillSummaryEntity(
        bill: bill,
        occurrences: [
          BillOccurrenceEntity(
            id: 1,
            billId: 1,
            periodKey: '1404-05', // Mordad last year (peak summer AC!)
            dueDate: JalaliDateUtils.epochFromJalali(Jalali(1404, 5, 15)),
            expectedAmount: 0,
            paidAmount: 1850000,
            status: BillOccurrenceStatus.paid,
          ),
          BillOccurrenceEntity(
            id: 2,
            billId: 1,
            periodKey: '1405-01',
            dueDate: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 15)),
            expectedAmount: 0,
            paidAmount: 500000,
            status: BillOccurrenceStatus.paid,
          ),
          BillOccurrenceEntity(
            id: 3,
            billId: 1,
            periodKey: '1405-02',
            dueDate: JalaliDateUtils.epochFromJalali(Jalali(1405, 2, 15)),
            expectedAmount: 0,
            paidAmount: 600000,
            status: BillOccurrenceStatus.paid,
          ),
          BillOccurrenceEntity(
            id: 4,
            billId: 1,
            periodKey: '1405-03',
            dueDate: JalaliDateUtils.epochFromJalali(Jalali(1405, 3, 15)),
            expectedAmount: 0,
            paidAmount: 700000,
            status: BillOccurrenceStatus.paid,
          ),
        ],
      );

      // Month 5 (Mordad) matches 1404-05 directly -> 1,850,000
      expect(summary.estimateForMonth(5), 1850000);
      // Month 4 (Tir) has no same-month history -> avg(700k, 600k, 500k) = 600,000
      expect(summary.estimateForMonth(4), 600000);
    });
  });

  group('RecurringBillRepository & UseCases (Floor DAO @transaction)', () {
    late _InMemoryRecurringBillDao dao;
    late RecurringBillLocalDataSource dataSource;
    late RecurringBillRepositoryImpl repository;

    setUp(() {
      dao = _InMemoryRecurringBillDao();
      dao.seedAccount(
        const Account(
          id: 1,
          name: 'حساب جاری ملت',
          initialBalance: 50000000,
          currentBalance: 50000000,
          colorHex: '#1565C0',
        ),
      );
      dao.seedAccount(
        const Account(
          id: 2,
          name: 'حساب بایگانی‌شده',
          initialBalance: 10000000,
          currentBalance: 10000000,
          colorHex: '#616161',
          isArchived: true,
        ),
      );
      dataSource = RecurringBillLocalDataSource(dao);
      repository = RecurringBillRepositoryImpl(dataSource);
    });

    test('create, idempotent generate, update defaultAmount keeps PAID/SKIPPED untouched', () async {
      final today = JalaliDateUtils.todayJalali();
      final prevMonth = JalaliDateUtils.addMonthsWithClamping(
        today,
        -1,
        preferredDay: 10,
      );

      final createUseCase = CreateRecurringBillUseCase(repository);
      final createRes = await createUseCase(
        CreateRecurringBillParams(
          title: 'اینترنت فیبر نوری',
          billKind: RecurringBillKind.subscription,
          billIdentifier: '02188990011',
          defaultAmount: 450000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: 10,
          defaultAccountId: 1,
          startDateEpoch: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
      );
      expect(createRes, isA<Success<int>>());
      final billId = (createRes as Success<int>).data;

      // Also generate explicitly for prevMonth and repeat to ensure idempotency
      final genUseCase = GenerateBillOccurrencesUseCase(repository);
      await genUseCase(targetMonth: prevMonth);
      final secondGen = await genUseCase(targetMonth: prevMonth);
      expect((secondGen as Success<int>).data, 0);

      var detail =
          (await repository.getBillDetail(billId) as Success<RecurringBillSummaryEntity>)
              .data;
      expect(detail.occurrences.length, greaterThanOrEqualTo(2));

      final sortedAsc = [...detail.occurrences]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      final firstOcc = sortedAsc.first;
      final payRes = await PayBillOccurrenceUseCase(repository)(
        PayBillOccurrenceParams(
          occurrenceId: firstOcc.id!,
          paidAmount: 450000,
          paidDateEpoch: JalaliDateUtils.epochFromJalali(today),
          accountId: 1,
          trackingCode: 'TRK-99',
          receiptPath: '/tmp/bill_receipt.webp',
        ),
      );
      expect(payRes, isA<Success<void>>());
      expect(dao.accounts[1]!.currentBalance, 49550000);

      // Update bill defaultAmount to 520,000 -> only PENDING occurrences should update
      final updateRes = await UpdateRecurringBillUseCase(repository)(
        UpdateRecurringBillParams(
          billId: billId,
          title: 'اینترنت فیبر نوری ۱۰۰ مگ',
          billKind: RecurringBillKind.subscription,
          billIdentifier: '02188990011',
          defaultAmount: 520000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: 10,
          defaultAccountId: 1,
          startDateEpoch: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
      );
      expect(updateRes, isA<Success<void>>());

      detail =
          (await repository.getBillDetail(billId) as Success<RecurringBillSummaryEntity>)
              .data;
      final afterFirst = detail.occurrences.firstWhere((o) => o.id == firstOcc.id);
      expect(afterFirst.status, BillOccurrenceStatus.paid);
      expect(afterFirst.expectedAmount, 450000);
      expect(afterFirst.paidAmount, 450000);
      for (final pending in detail.occurrences.where((o) => o.isPending)) {
        expect(pending.expectedAmount, 520000);
      }
    });

    test('pay validates archived account, rollback refunds balance & deletes tx, skip/unskip & updateAmount work', () async {
      final today = JalaliDateUtils.todayJalali();
      final billId = (await CreateRecurringBillUseCase(repository)(
        CreateRecurringBillParams(
          title: 'شارژ ساختمان',
          billKind: RecurringBillKind.housing,
          defaultAmount: 1200000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          startDateEpoch: JalaliDateUtils.epochFromJalali(today),
        ),
      ) as Success<int>)
          .data;

      var detail =
          (await repository.getBillDetail(billId) as Success<RecurringBillSummaryEntity>)
              .data;
      final occId = detail.occurrences.first.id!;

      // Update amount for just this period
      final amtRes = await UpdateBillOccurrenceAmountUseCase(repository)(
        occurrenceId: occId,
        newExpectedAmount: 1350000,
      );
      expect(amtRes, isA<Success<void>>());

      // Archived account rejected cleanly
      final archivedRes = await PayBillOccurrenceUseCase(repository)(
        PayBillOccurrenceParams(
          occurrenceId: occId,
          paidAmount: 1350000,
          paidDateEpoch: JalaliDateUtils.epochFromJalali(today),
          accountId: 2,
        ),
      );
      expect(archivedRes, isA<Err<void>>());
      expect(dao.accounts[2]!.currentBalance, 10000000);

      // Pay from active account 1
      final okPay = await PayBillOccurrenceUseCase(repository)(
        PayBillOccurrenceParams(
          occurrenceId: occId,
          paidAmount: 1350000,
          paidDateEpoch: JalaliDateUtils.epochFromJalali(today),
          accountId: 1,
        ),
      );
      expect(okPay, isA<Success<void>>());
      expect(dao.accounts[1]!.currentBalance, 48650000);
      expect(dao.transactions.length, 1);

      // Cannot skip PAID occurrence
      final skipPaid = await SkipBillOccurrenceUseCase(repository)(occId);
      expect(skipPaid, isA<Err<void>>());

      // Rollback refunds balance and deletes tx
      final rollbackRes = await RollbackBillOccurrencePaymentUseCase(repository)(occId);
      expect(rollbackRes, isA<Success<String?>>());
      expect(dao.accounts[1]!.currentBalance, 50000000);
      expect(dao.transactions.isEmpty, isTrue);

      // Now skip and unskip
      expect(
        await SkipBillOccurrenceUseCase(repository)(occId, note: 'معاف این ماه'),
        isA<Success<void>>(),
      );
      detail =
          (await repository.getBillDetail(billId) as Success<RecurringBillSummaryEntity>)
              .data;
      expect(detail.occurrences.first.status, BillOccurrenceStatus.skipped);
      expect(detail.occurrences.first.expectedAmount, 1350000);

      expect(await UnskipBillOccurrenceUseCase(repository)(occId), isA<Success<void>>());
      detail =
          (await repository.getBillDetail(billId) as Success<RecurringBillSummaryEntity>)
              .data;
      expect(detail.occurrences.first.status, BillOccurrenceStatus.pending);
    });

    test('renewBill archives old contract while keeping history and starts new active bill', () async {
      final today = JalaliDateUtils.todayJalali();
      final oldStart = JalaliDateUtils.addMonthsWithClamping(today, -1, preferredDay: 1);
      final oldId = (await CreateRecurringBillUseCase(repository)(
        CreateRecurringBillParams(
          title: 'اجاره دفتر',
          billKind: RecurringBillKind.housing,
          defaultAmount: 15000000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: 1,
          startDateEpoch: JalaliDateUtils.epochFromJalali(oldStart),
          endDateEpoch: JalaliDateUtils.epochFromJalali(today),
          renewalReminderDays: 15,
        ),
      ) as Success<int>)
          .data;

      final renewRes = await RenewRecurringBillUseCase(repository)(
        RenewRecurringBillParams(
          oldBillId: oldId,
          newDefaultAmount: 19500000,
          newStartDateEpoch: JalaliDateUtils.epochFromJalali(today),
          newEndDateEpoch: JalaliDateUtils.epochFromJalali(
            JalaliDateUtils.addMonthsWithClamping(today, 12),
          ),
          renewalReminderDays: 30,
          note: 'تمدید سال جدید',
        ),
      );
      expect(renewRes, isA<Success<int>>());
      final newId = (renewRes as Success<int>).data;
      expect(newId, isNot(oldId));

      final oldDetail =
          (await repository.getBillDetail(oldId) as Success<RecurringBillSummaryEntity>)
              .data;
      final newDetail =
          (await repository.getBillDetail(newId) as Success<RecurringBillSummaryEntity>)
              .data;
      expect(oldDetail.bill.isActive, isFalse);
      expect(oldDetail.occurrences, isNotEmpty);
      expect(newDetail.bill.isActive, isTrue);
      expect(newDetail.bill.defaultAmount, 19500000);
      expect(newDetail.occurrences, isNotEmpty);
    });

    test('deleteBill returns only truly orphan receipt paths', () async {
      final today = JalaliDateUtils.todayJalali();
      final billId = (await CreateRecurringBillUseCase(repository)(
        CreateRecurringBillParams(
          title: 'گاز خانگی',
          billKind: RecurringBillKind.utility,
          defaultAmount: 250000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          startDateEpoch: JalaliDateUtils.epochFromJalali(today),
        ),
      ) as Success<int>)
          .data;

      final detail =
          (await repository.getBillDetail(billId) as Success<RecurringBillSummaryEntity>)
              .data;
      final occId = detail.occurrences.first.id!;
      await PayBillOccurrenceUseCase(repository)(
        PayBillOccurrenceParams(
          occurrenceId: occId,
          paidAmount: 250000,
          paidDateEpoch: JalaliDateUtils.epochFromJalali(today),
          accountId: null,
          receiptPath: '/receipts/orphan_bill.webp',
        ),
      );

      final delRes = await DeleteRecurringBillUseCase(repository)(billId);
      expect(delRes, isA<Success<List<String>>>());
      expect((delRes as Success<List<String>>).data, ['/receipts/orphan_bill.webp']);
      expect(dao.bills.containsKey(billId), isFalse);
      expect(dao.occurrences.isEmpty, isTrue);
    });

    test('expense category seeding inserts Persian defaults once when empty', () async {
      final first = await repository.getExpenseCategories();
      final second = await repository.getExpenseCategories();
      expect(first, isA<Success>());
      expect((first as Success).data.length, 7);
      expect((second as Success).data.length, 7);
    });
  });

  group('DashboardRepositoryImpl Safe-to-Spend & Recurring Bills integration', () {
    test('lazy-generates current month and deducts PENDING non-salary bills conservatively', () async {
      final dao = _InMemoryRecurringBillDao();
      final billDs = RecurringBillLocalDataSource(dao);
      final billRepo = RecurringBillRepositoryImpl(billDs);
      final today = JalaliDateUtils.todayJalali();

      // 1) Normal fixed monthly bill due today -> should deduct 2,000,000
      await billRepo.createBill(
        CreateRecurringBillParams(
          title: 'شارژ ساختمان',
          billKind: RecurringBillKind.housing,
          defaultAmount: 2000000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          paymentMethod: BillPaymentMethod.manual,
          startDateEpoch: JalaliDateUtils.epochFromJalali(today),
        ),
      );

      // 2) Salary-deduction bill -> must NOT deduct from bank Safe-to-Spend
      await billRepo.createBill(
        CreateRecurringBillParams(
          title: 'بیمه تکمیلی کسر از حقوق',
          billKind: RecurringBillKind.insurance,
          defaultAmount: 3000000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          paymentMethod: BillPaymentMethod.salaryDeduction,
          startDateEpoch: JalaliDateUtils.epochFromJalali(today),
        ),
      );

      // 3) Variable bill with prior month paid history -> uses estimated 850,000
      // (defaultAmount: 0 so BillOccurrenceGenerator resolves historical estimate for current month)
      final prevMonth = JalaliDateUtils.addMonthsWithClamping(
        today,
        -1,
        preferredDay: today.day,
      );
      final varBillId = (await billRepo.createBill(
        CreateRecurringBillParams(
          title: 'قبض برق',
          billKind: RecurringBillKind.utility,
          defaultAmount: 0,
          isVariableAmount: true,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          startDateEpoch: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
      ) as Success<int>)
          .data;
      await billRepo.generateOccurrencesForMonth(prevMonth);
      final prevOcc = (await dao.getOccurrencesByBill(varBillId)).first;
      await billRepo.payOccurrence(
        PayBillOccurrenceParams(
          occurrenceId: prevOcc.id!,
          paidAmount: 850000,
          paidDateEpoch: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
      );

      final dashboardRepo = DashboardRepositoryImpl(
        accountLocalDataSource: _FakeAccountLocalDataSource([
          const Account(
            id: 1,
            name: 'حساب اصلی',
            initialBalance: 10000000,
            currentBalance: 10000000,
            colorHex: '#1565C0',
          ),
        ]),
        installmentLocalDataSource: _FakeInstallmentLocalDataSource(),
        recurringBillLocalDataSource: billDs,
      );

      final res = await dashboardRepo.getSummary();
      expect(res, isA<Success<DashboardSummaryEntity>>());
      final summary = (res as Success<DashboardSummaryEntity>).data;

      expect(summary.totalBalance, 10000000);
      // 2,000,000 (housing) + 850,000 (variable electricity estimate) = 2,850,000
      expect(summary.monthlyBillsCommitment, 2850000);
      expect(summary.monthlyObligations, 2850000);
      expect(summary.safeToSpend, 7150000);
      expect(summary.upcomingBills.length, 3);
      expect(summary.overdueBillsCount, 0);
    });

    test('counts overdue bills from previous month cleanly', () async {
      final dao = _InMemoryRecurringBillDao();
      final billDs = RecurringBillLocalDataSource(dao);
      final billRepo = RecurringBillRepositoryImpl(billDs);
      final today = JalaliDateUtils.todayJalali();
      final prevMonth = JalaliDateUtils.addMonthsWithClamping(
        today,
        -1,
        preferredDay: today.day,
      );

      await billRepo.createBill(
        CreateRecurringBillParams(
          title: 'اجاره',
          billKind: RecurringBillKind.housing,
          defaultAmount: 4000000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: today.day,
          startDateEpoch: JalaliDateUtils.epochFromJalali(prevMonth),
        ),
      );
      await billRepo.generateOccurrencesForMonth(prevMonth);

      final dashboardRepo = DashboardRepositoryImpl(
        accountLocalDataSource: _FakeAccountLocalDataSource([
          const Account(
            id: 1,
            name: 'حساب اصلی',
            initialBalance: 12000000,
            currentBalance: 12000000,
            colorHex: '#1565C0',
          ),
        ]),
        installmentLocalDataSource: _FakeInstallmentLocalDataSource(),
        recurringBillLocalDataSource: billDs,
      );

      final summary =
          (await dashboardRepo.getSummary() as Success<DashboardSummaryEntity>)
              .data;
      expect(summary.overdueBillsCount, 1);
      expect(summary.overdueBillsAmount, 4000000);
      expect(summary.totalOverdueCount, 1);
      // Both prev month (overdue, 4M) and current month (due in current month, 4M) are unpaid <= monthEnd
      expect(summary.monthlyBillsCommitment, 8000000);
      expect(summary.safeToSpend, 4000000);
    });
  });

  group('Validators & Failures sanity check', () {
    test('UpdateRecurringBillUseCase rejects invalid dueDayOfMonth', () async {
      final dao = _InMemoryRecurringBillDao();
      final repo = RecurringBillRepositoryImpl(RecurringBillLocalDataSource(dao));
      final res = await UpdateRecurringBillUseCase(repo)(
        UpdateRecurringBillParams(
          billId: 1,
          title: 'تست',
          billKind: RecurringBillKind.other,
          defaultAmount: 100000,
          billingCycle: BillingCycle.monthly,
          dueDayOfMonth: 35,
          startDateEpoch: JalaliDateUtils.epochFromJalali(Jalali(1405, 1, 1)),
        ),
      );
      expect(res, isA<Err<void>>());
      expect((res as Err<void>).failure, isA<ValidationFailure>());
    });
  });
}
