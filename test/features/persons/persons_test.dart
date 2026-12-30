import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    hide Person;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/usecases/create_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_all_accounts_usecase.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paapp/features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/persons/data/datasources/person_dao.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';
import 'package:paapp/features/persons/data/models/person_entry_item.dart';
import 'package:paapp/features/persons/data/models/settlement_checkpoint.dart';
import 'package:paapp/features/persons/data/repositories/person_reminder_scheduler_impl.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/close_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_person_detail_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/reopen_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_usecase.dart';
import 'package:paapp/features/persons/presentation/bindings/person_detail_binding.dart';
import 'package:paapp/features/persons/presentation/bindings/persons_binding.dart';
import 'package:paapp/features/persons/presentation/controllers/person_detail_controller.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';
import 'package:paapp/features/persons/presentation/services/person_statement_exporter.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';
import 'package:timezone/timezone.dart' as tz;

class _SpyImageStorageService extends ImageStorageService {
  final List<String> deletedPaths = [];

  @override
  Future<void> deleteReceipt(String? relativePath) async {
    if (relativePath != null && relativePath.isNotEmpty) {
      deletedPaths.add(relativePath);
    }
  }
}

class _InMemoryPersonsStore {
  int personSeq = 0;
  int entrySeq = 0;
  int itemSeq = 0;
  int checkpointSeq = 0;
  int accountSeq = 0;
  int txSeq = 0;
  int planSeq = 0;
  int instSeq = 0;
  int billSeq = 0;
  int occSeq = 0;
  int chequeSeq = 0;

  final Map<int, Person> persons = {};
  final Map<int, PersonEntry> entries = {};
  final Map<int, PersonEntryItem> items = {};
  final Map<int, SettlementCheckpoint> checkpoints = {};
  final Map<int, Account> accounts = {};
  final Map<int, AccountTransaction> transactions = {};
  final Map<int, InstallmentPlan> plans = {};
  final Map<int, Installment> installments = {};
  final Map<int, InstallmentPayment> payments = {};
  final Map<int, PlanAttachment> attachments = {};
  final Map<int, RecurringBill> bills = {};
  final Map<int, BillOccurrence> occurrences = {};
  final Map<int, Cheque> cheques = {};
}

class _InMemoryPersonDao extends PersonDao {
  final _InMemoryPersonsStore store;
  _InMemoryPersonDao(this.store);

  @override
  Future<List<Person>> getAllPersons() async =>
      store.persons.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<Person?> getPersonById(int id) async => store.persons[id];

  @override
  Future<int> insertPerson(Person person) async {
    final id = ++store.personSeq;
    store.persons[id] = Person(
      id: id,
      name: person.name,
      phone: person.phone,
      cardNumber: person.cardNumber,
      iban: person.iban,
      groupTag: person.groupTag,
      includeInNetWorth: person.includeInNetWorth,
      createdAt: person.createdAt,
    );
    return id;
  }

  @override
  Future<void> updatePerson(Person person) async {
    if (person.id != null) store.persons[person.id!] = person;
  }

  @override
  Future<void> deletePersonById(int id) async {
    final removedEntryIds = store.entries.values
        .where((e) => e.personId == id)
        .map((e) => e.id)
        .whereType<int>()
        .toSet();
    store.items.removeWhere((_, item) => removedEntryIds.contains(item.entryId));
    store.entries.removeWhere((_, e) => e.personId == id);
    store.checkpoints.removeWhere((_, cp) => cp.personId == id);
    store.persons.remove(id);
  }

  @override
  Future<List<PersonEntry>> getEntriesByPerson(int personId) async =>
      store.entries.values.where((e) => e.personId == personId).toList()
        ..sort((a, b) {
          final d = b.entryDate.compareTo(a.entryDate);
          return d != 0 ? d : (b.id ?? 0).compareTo(a.id ?? 0);
        });

  @override
  Future<List<PersonEntry>> getAllOpenEntries() async =>
      store.entries.values.where((e) => e.settlementId == null).toList();

  @override
  Future<List<PersonEntry>> getOpenEntriesWithDueDate() async =>
      store.entries.values
          .where((e) => e.settlementId == null && e.dueDate != null)
          .toList()
        ..sort((a, b) {
          final d = a.dueDate!.compareTo(b.dueDate!);
          return d != 0 ? d : (a.id ?? 0).compareTo(b.id ?? 0);
        });

  @override
  Future<PersonEntry?> getEntryById(int id) async => store.entries[id];

  @override
  Future<int> insertEntry(PersonEntry entry) async {
    final id = ++store.entrySeq;
    store.entries[id] = PersonEntry(
      id: id,
      personId: entry.personId,
      type: entry.type,
      amount: entry.amount,
      title: entry.title,
      note: entry.note,
      entryDate: entry.entryDate,
      dueDate: entry.dueDate,
      trackingCode: entry.trackingCode,
      receiptPath: entry.receiptPath,
      linkedAccountTxId: entry.linkedAccountTxId,
      settlementId: entry.settlementId,
      targetEntryId: entry.targetEntryId,
    );
    return id;
  }

  @override
  Future<void> updateEntry(PersonEntry entry) async {
    if (entry.id != null) store.entries[entry.id!] = entry;
  }

  @override
  Future<void> deleteEntryById(int id) async {
    store.items.removeWhere((_, item) => item.entryId == id);
    store.entries.remove(id);
  }

  @override
  Future<List<PersonEntryItem>> getItemsByEntry(int entryId) async =>
      store.items.values.where((i) => i.entryId == entryId).toList()
        ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));

  @override
  Future<List<PersonEntryItem>> getItemsByPerson(int personId) async {
    final entryIds = store.entries.values
        .where((e) => e.personId == personId)
        .map((e) => e.id)
        .whereType<int>()
        .toSet();
    return store.items.values
        .where((i) => entryIds.contains(i.entryId))
        .toList()
      ..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
  }

  @override
  Future<void> insertEntryItems(List<PersonEntryItem> items) async {
    for (final item in items) {
      final id = ++store.itemSeq;
      store.items[id] = PersonEntryItem(
        id: id,
        entryId: item.entryId,
        itemTitle: item.itemTitle,
        itemAmount: item.itemAmount,
      );
    }
  }

  @override
  Future<void> deleteItemsByEntry(int entryId) async {
    store.items.removeWhere((_, item) => item.entryId == entryId);
  }

  @override
  Future<List<SettlementCheckpoint>> getCheckpointsByPerson(
    int personId,
  ) async =>
      store.checkpoints.values.where((c) => c.personId == personId).toList()
        ..sort((a, b) {
          final d = b.settledAt.compareTo(a.settledAt);
          return d != 0 ? d : (b.id ?? 0).compareTo(a.id ?? 0);
        });

  @override
  Future<int> insertCheckpoint(SettlementCheckpoint checkpoint) async {
    final id = ++store.checkpointSeq;
    store.checkpoints[id] = SettlementCheckpoint(
      id: id,
      personId: checkpoint.personId,
      settledAt: checkpoint.settledAt,
      note: checkpoint.note,
    );
    return id;
  }

  @override
  Future<void> assignOpenEntriesToCheckpoint(
    int personId,
    int checkpointId,
  ) async {
    for (final key in store.entries.keys.toList()) {
      final e = store.entries[key]!;
      if (e.personId == personId && e.settlementId == null) {
        store.entries[key] = PersonEntry(
          id: e.id,
          personId: e.personId,
          type: e.type,
          amount: e.amount,
          title: e.title,
          note: e.note,
          entryDate: e.entryDate,
          dueDate: e.dueDate,
          trackingCode: e.trackingCode,
          receiptPath: e.receiptPath,
          linkedAccountTxId: e.linkedAccountTxId,
          settlementId: checkpointId,
          targetEntryId: e.targetEntryId,
        );
      }
    }
  }

  @override
  Future<void> clearEntriesCheckpoint(int checkpointId) async {
    for (final key in store.entries.keys.toList()) {
      final e = store.entries[key]!;
      if (e.settlementId == checkpointId) {
        store.entries[key] = PersonEntry(
          id: e.id,
          personId: e.personId,
          type: e.type,
          amount: e.amount,
          title: e.title,
          note: e.note,
          entryDate: e.entryDate,
          dueDate: e.dueDate,
          trackingCode: e.trackingCode,
          receiptPath: e.receiptPath,
          linkedAccountTxId: e.linkedAccountTxId,
          settlementId: null,
          targetEntryId: e.targetEntryId,
        );
      }
    }
  }

  @override
  Future<void> deleteCheckpointById(int checkpointId) async {
    store.checkpoints.remove(checkpointId);
  }

  @override
  Future<List<InstallmentPlan>> getInstallmentPlansByPerson(int personId) async =>
      store.plans.values.where((p) => p.personId == personId).toList();

  @override
  Future<List<Installment>> getInstallmentsForPersonPlans(int personId) async {
    final planIds = store.plans.values
        .where((p) => p.personId == personId)
        .map((p) => p.id)
        .whereType<int>()
        .toSet();
    return store.installments.values
        .where((i) => planIds.contains(i.planId))
        .toList();
  }

  @override
  Future<List<RecurringBill>> getRecurringBillsByPerson(int personId) async =>
      store.bills.values.where((b) => b.personId == personId).toList();

  @override
  Future<List<BillOccurrence>> getBillOccurrencesForPersonBills(
    int personId,
  ) async {
    final billIds = store.bills.values
        .where((b) => b.personId == personId)
        .map((b) => b.id)
        .whereType<int>()
        .toSet();
    return store.occurrences.values
        .where((o) => billIds.contains(o.billId))
        .toList();
  }

  @override
  Future<List<Cheque>> getChequesByPerson(int personId) async =>
      store.cheques.values.where((c) => c.personId == personId).toList();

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
  Future<List<PersonEntry>> getPersonEntriesByReceiptPath(
    String receiptPath,
  ) async =>
      store.entries.values
          .where((e) => e.receiptPath == receiptPath)
          .toList();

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
  Future<List<PlanAttachment>> getAttachmentsByFilePath(
    String filePath,
  ) async =>
      store.attachments.values
          .where((a) => a.filePath == filePath)
          .toList();

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async =>
      store.cheques.values
          .where((c) => c.receiptPath == receiptPath)
          .toList();

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
    String receiptPath,
  ) async =>
      store.occurrences.values
          .where((o) => o.receiptPath == receiptPath)
          .toList();
}

class _FakeAccountLocalDataSource implements AccountLocalDataSource {
  final _InMemoryPersonsStore store;
  _FakeAccountLocalDataSource(this.store);

  @override
  Future<List<Account>> getAllAccounts() async => store.accounts.values.toList();

  @override
  Future<List<Account>> getActiveAccounts() async =>
      store.accounts.values.where((a) => !a.isArchived).toList();

  @override
  Future<Account?> getAccountById(int id) async => store.accounts[id];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EmptyInstallmentLocalDataSource implements InstallmentLocalDataSource {
  @override
  Future<List<InstallmentPlan>> getAllPlans() async => const [];

  @override
  Future<List<Installment>> getAllInstallments() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationAdapter implements NotificationPluginAdapter {
  final Map<int, ({String title, String body, String? payload})> pending = {};

  @override
  Future<bool> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async =>
      true;

  @override
  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {}

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() async =>
      null;

  @override
  Future<bool?> requestAndroidNotificationsPermission() async => true;

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() async => true;

  @override
  Future<bool?> areAndroidNotificationsEnabled() async => true;

  @override
  Future<bool?> canAndroidScheduleExactNotifications() async => true;

  @override
  Future<bool?> openAndroidNotificationSettings() async => true;

  @override
  Future<bool?> requestIosPermissions() async => true;

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {}

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
  }) async {
    pending[id] = (title: title, body: body, payload: payload);
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async =>
      pending.entries
          .map(
            (e) => PendingNotificationRequest(
              e.key,
              e.value.title,
              e.value.body,
              e.value.payload,
            ),
          )
          .toList();

  @override
  Future<void> cancel({required int id}) async {
    pending.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    pending.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _InMemoryPersonsStore store;
  late _SpyImageStorageService imageSpy;
  late PersonLocalDataSource localDataSource;
  late PersonRepository repository;

  late CreatePersonUseCase createPersonUseCase;
  late UpdatePersonUseCase updatePersonUseCase;
  late DeletePersonUseCase deletePersonUseCase;
  late GetAllPersonsUseCase getAllPersonsUseCase;
  late GetPersonDetailUseCase getPersonDetailUseCase;
  late CreatePersonEntryUseCase createEntryUseCase;
  late UpdatePersonEntryUseCase updateEntryUseCase;
  late DeletePersonEntryUseCase deleteEntryUseCase;
  late CloseSettlementPeriodUseCase closeSettlementUseCase;
  late ReopenSettlementPeriodUseCase reopenSettlementUseCase;

  setUp(() {
    store = _InMemoryPersonsStore();
    imageSpy = _SpyImageStorageService();
    final dao = _InMemoryPersonDao(store);
    localDataSource = PersonLocalDataSource(dao);
    repository = PersonRepositoryImpl(localDataSource, imageSpy);

    createPersonUseCase = CreatePersonUseCase(repository);
    updatePersonUseCase = UpdatePersonUseCase(repository);
    deletePersonUseCase = DeletePersonUseCase(repository);
    getAllPersonsUseCase = GetAllPersonsUseCase(repository);
    getPersonDetailUseCase = GetPersonDetailUseCase(repository);
    createEntryUseCase = CreatePersonEntryUseCase(repository);
    updateEntryUseCase = UpdatePersonEntryUseCase(repository);
    deleteEntryUseCase = DeletePersonEntryUseCase(repository);
    closeSettlementUseCase = CloseSettlementPeriodUseCase(repository);
    reopenSettlementUseCase = ReopenSettlementPeriodUseCase(repository);

    store.accounts[1] = const Account(
      id: 1,
      name: 'ملت جاری',
      initialBalance: 50000000,
      currentBalance: 50000000,
      colorHex: '#1565C0',
    );
    store.accounts[2] = const Account(
      id: 2,
      name: 'سامان پس‌انداز',
      initialBalance: 20000000,
      currentBalance: 20000000,
      colorHex: '#2E7D32',
    );
  });

  group('Person CRUD & Validation', () {
    test('validates name, card 16-digit & IBAN normalization', () async {
      final emptyRes = await createPersonUseCase(
        const CreatePersonParams(name: '   '),
      );
      expect(emptyRes, isA<Err<int>>());

      final badCard = await createPersonUseCase(
        const CreatePersonParams(name: 'علی', cardNumber: '603799'),
      );
      expect(badCard, isA<Err<int>>());

      final badIban = await createPersonUseCase(
        const CreatePersonParams(name: 'علی', iban: 'IR1234'),
      );
      expect(badIban, isA<Err<int>>());

      final okRes = await createPersonUseCase(
        const CreatePersonParams(
          name: '  سارا محمدی  ',
          phone: '۰۹۱۲-۳۴۵-۶۷۸۹',
          cardNumber: '۶۰۳۷ ۹۹۱۱ ۲۲۳۳ ۴۴۵۵',
          iban: '120170000000123456789012',
          groupTag: PersonGroupTag.colleague,
          includeInNetWorth: true,
        ),
      );
      expect(okRes, isA<Success<int>>());
      final personId = (okRes as Success<int>).data;

      final listRes = await getAllPersonsUseCase();
      final list = (listRes as Success).data;
      expect(list.length, 1);
      expect(list.first.id, personId);
      expect(list.first.name, 'سارا محمدی');
      expect(list.first.phone, '09123456789');
      expect(list.first.cardNumber, '6037991122334455');
      expect(list.first.iban, 'IR120170000000123456789012');
      expect(list.first.group, PersonGroupTag.colleague);

      final updRes = await updatePersonUseCase(
        UpdatePersonParams(
          id: personId,
          name: 'سارا محمدی راد',
          groupTag: PersonGroupTag.family,
          includeInNetWorth: false,
        ),
      );
      expect(updRes, isA<Success<void>>());
      final updatedList = (await getAllPersonsUseCase() as Success).data;
      expect(updatedList.first.name, 'سارا محمدی راد');
      expect(updatedList.first.group, PersonGroupTag.family);
      expect(updatedList.first.includeInNetWorth, isFalse);
    });
  });

  group('Ledger Operations, Itemized Breakdown & Date Normalization', () {
    test(
      'computes NetBalance across 4 operations, locks amount to items sum & normalizes dates to 12:00',
      () async {
        final personId = (await createPersonUseCase(
          const CreatePersonParams(name: 'رضا'),
        ) as Success<int>)
            .data;

        final rawEpoch = DateTime(2026, 5, 10, 23, 50).millisecondsSinceEpoch;
        final rawDueEpoch = DateTime(2026, 5, 20, 1, 15).millisecondsSinceEpoch;

        // Invalid item fails validation
        final invalidItem = await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.creditIncrease,
            amount: 500000,
            title: 'خرید مشترک',
            entryDate: rawEpoch,
            items: const [
              PersonEntryItemEntity(itemTitle: '  ', itemAmount: 500000),
            ],
          ),
        );
        expect(invalidItem, isA<Err<int>>());

        // 1) CREDIT_INCREASE with 2 items -> amount locked to 1,500,000 even if caller passed 999
        final creditId = (await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.creditIncrease,
            amount: 999,
            title: 'خرید گروهی',
            entryDate: rawEpoch,
            dueDate: rawDueEpoch,
            items: const [
              PersonEntryItemEntity(itemTitle: 'پیتزا', itemAmount: 900000),
              PersonEntryItemEntity(itemTitle: 'نوشیدنی', itemAmount: 600000),
            ],
          ),
        ) as Success<int>)
            .data;

        // 2) DEBT_INCREASE -> -400,000 (Net = +1,100,000)
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.debtIncrease,
            amount: 400000,
            title: 'خرید نان و میوه توسط رضا',
            entryDate: rawEpoch,
          ),
        );

        // 3) PAYMENT_RECEIVED -> -500,000 (Net = +600,000)
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.paymentReceived,
            amount: 500000,
            title: 'واریز نقدی',
            entryDate: rawEpoch,
          ),
        );

        // 4) PAYMENT_MADE -> +200,000 (Net = +800,000)
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.paymentMade,
            amount: 200000,
            title: 'پرداخت مابه‌التفاوت',
            entryDate: rawEpoch,
          ),
        );

        final detail =
            (await getPersonDetailUseCase(personId) as Success<PersonDetailEntity>)
                .data;
        expect(detail.netBalance, 800000);
        expect(detail.openEntries.length, 4);

        final itemizedEntry =
            detail.openEntries.firstWhere((e) => e.id == creditId);
        expect(itemizedEntry.amount, 1500000);
        expect(itemizedEntry.items.length, 2);

        final normEntryDt =
            DateTime.fromMillisecondsSinceEpoch(itemizedEntry.entryDate);
        final normDueDt =
            DateTime.fromMillisecondsSinceEpoch(itemizedEntry.dueDate!);
        expect(normEntryDt.hour, 12);
        expect(normDueDt.hour, 12);
      },
    );
  });

  group('Atomic Bank Account Sync, Rollback & Orphan Receipt Cleanup', () {
    test(
      'syncs bank balances on create, reverses & switches on edit, reverts on delete and person delete',
      () async {
        final personId = (await createPersonUseCase(
          const CreatePersonParams(name: 'امیر'),
        ) as Success<int>)
            .data;
        final todayEpoch = JalaliDateUtils.epochFromJalali(
          JalaliDateUtils.todayJalali(),
        );

        // Create PAYMENT_MADE from Account 1 (50M -> 45M)
        final entryId = (await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.paymentMade,
            amount: 5000000,
            title: 'پرداخت قرض',
            entryDate: todayEpoch,
            receiptPath: 'receipts/old_p1.webp',
            accountId: 1,
          ),
        ) as Success<int>)
            .data;
        expect(store.accounts[1]!.currentBalance, 45000000);
        expect(store.transactions.values.single.type, 'PERSON_SETTLEMENT_OUT');

        // Edit entry -> switch to PAYMENT_RECEIVED into Account 2 (3M) with new receipt
        final updRes = await updateEntryUseCase(
          UpdatePersonEntryParams(
            id: entryId,
            personId: personId,
            type: PersonEntryType.paymentReceived,
            amount: 3000000,
            title: 'دریافت وجه اصلاحی',
            entryDate: todayEpoch,
            receiptPath: 'receipts/new_p1.webp',
            accountId: 2,
          ),
        );
        expect(updRes, isA<Success<void>>());
        expect(store.accounts[1]!.currentBalance, 50000000); // Reverted!
        expect(store.accounts[2]!.currentBalance, 23000000); // Credited!
        expect(store.transactions.values.single.type, 'PERSON_SETTLEMENT_IN');
        expect(imageSpy.deletedPaths, ['receipts/old_p1.webp']);

        // Delete entry -> reverts Account 2 back to 20M and cleans up new_p1.webp
        final delRes = await deleteEntryUseCase(entryId);
        expect(delRes, isA<Success<void>>());
        expect(store.accounts[2]!.currentBalance, 20000000);
        expect(store.transactions, isEmpty);
        expect(imageSpy.deletedPaths, [
          'receipts/old_p1.webp',
          'receipts/new_p1.webp',
        ]);

        // Create two entries (one shared receipt with cheque, one unique receipt) and delete person
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.creditIncrease,
            amount: 2000000,
            title: 'پرداخت با حساب ۱',
            entryDate: todayEpoch,
            receiptPath: 'receipts/shared_receipt.webp',
            accountId: 1,
          ),
        );
        store.cheques[99] = Cheque(
          id: 99,
          type: 'ISSUED',
          amount: 2000000,
          dueDate: todayEpoch,
          bankName: 'ملی',
          status: 'PENDING',
          receiptPath: 'receipts/shared_receipt.webp',
        );
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.debtIncrease,
            amount: 1000000,
            title: 'بدهی با حساب ۲',
            entryDate: todayEpoch,
            receiptPath: 'receipts/unique_person.webp',
            accountId: 2,
          ),
        );
        expect(store.accounts[1]!.currentBalance, 48000000);
        expect(store.accounts[2]!.currentBalance, 21000000);

        final delPersonRes = await deletePersonUseCase(personId);
        expect(delPersonRes, isA<Success<void>>());
        expect(store.accounts[1]!.currentBalance, 50000000);
        expect(store.accounts[2]!.currentBalance, 20000000);
        expect(store.persons, isEmpty);
        expect(store.entries, isEmpty);
        // Shared receipt must NOT be deleted; unique_person.webp MUST be deleted
        expect(imageSpy.deletedPaths.contains('receipts/shared_receipt.webp'),
            isFalse);
        expect(imageSpy.deletedPaths.contains('receipts/unique_person.webp'),
            isTrue);
      },
    );
  });

  group('Settlement Checkpoints & Safe Reopen', () {
    test(
      'requires NetBalance == 0 to close, locks closed entries read-only & cascades reopen on older periods',
      () async {
        final personId = (await createPersonUseCase(
          const CreatePersonParams(name: 'مریم'),
        ) as Success<int>)
            .data;
        final d1 = JalaliDateUtils.epochFromJalali(
          JalaliDateUtils.todayJalali(),
        );

        // Cannot close empty
        expect(
          await closeSettlementUseCase(personId: personId),
          isA<Err<int>>(),
        );

        // Period 1 entries
        final e1 = (await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.creditIncrease,
            amount: 1000000,
            title: 'طلب دوره ۱',
            entryDate: d1,
          ),
        ) as Success<int>)
            .data;

        // Non-zero balance cannot close
        expect(
          await closeSettlementUseCase(personId: personId),
          isA<Err<int>>(),
        );

        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.paymentReceived,
            amount: 1000000,
            title: 'تسویه دوره ۱',
            entryDate: d1,
          ),
        );

        // Close Period 1
        final cp1 = (await closeSettlementUseCase(
          personId: personId,
          note: 'تسویه اول',
        ) as Success<int>)
            .data;

        // Verify closed entries are read-only
        final editClosed = await updateEntryUseCase(
          UpdatePersonEntryParams(
            id: e1,
            personId: personId,
            type: PersonEntryType.creditIncrease,
            amount: 1200000,
            title: 'تغییر غیرمجاز',
            entryDate: d1,
          ),
        );
        expect(editClosed, isA<Err<void>>());
        expect(await deleteEntryUseCase(e1), isA<Err<void>>());

        // Period 2 entries
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.debtIncrease,
            amount: 500000,
            title: 'بدهی دوره ۲',
            entryDate: d1 + 86400000,
          ),
        );
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: personId,
            type: PersonEntryType.paymentMade,
            amount: 500000,
            title: 'تسویه دوره ۲',
            entryDate: d1 + 86400000,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 2));
        final cp2 = (await closeSettlementUseCase(
          personId: personId,
          note: 'تسویه دوم',
        ) as Success<int>)
            .data;

        final detailAfter2 =
            (await getPersonDetailUseCase(personId) as Success<PersonDetailEntity>)
                .data;
        expect(detailAfter2.openEntries, isEmpty);
        expect(detailAfter2.closedPeriods.length, 2);
        expect(detailAfter2.netBalance, 0);

        // Reopen older period cp1 -> must cascade and reopen both cp2 and cp1
        final reopenRes = await reopenSettlementUseCase(
          personId: personId,
          checkpointId: cp1,
        );
        expect(reopenRes, isA<Success<void>>());

        final detailReopened =
            (await getPersonDetailUseCase(personId) as Success<PersonDetailEntity>)
                .data;
        expect(detailReopened.closedPeriods, isEmpty);
        expect(detailReopened.openEntries.length, 4);
        expect(detailReopened.netBalance, 0);
        expect(store.checkpoints.containsKey(cp2), isFalse);
      },
    );
  });

  group('Read-only Linked Commitments', () {
    test('surfaces linked plans, bills & cheques without creating ledger entries', () async {
      final personId = (await createPersonUseCase(
        const CreatePersonParams(name: 'شخص مرتبط'),
      ) as Success<int>)
          .data;
      final todayEpoch = JalaliDateUtils.epochFromJalali(
        JalaliDateUtils.todayJalali(),
      );

      store.plans[1] = InstallmentPlan(
        id: 1,
        category: 'PERSONAL_INSTALLMENT',
        title: 'وام خانگی',
        providerName: 'شخص مرتبط',
        totalAmount: 10000000,
        totalCount: 10,
        guaranteeType: 'NONE',
        intervalType: 'MONTHLY',
        reminderDaysJson: '[1,0]',
        personId: personId,
        createdAt: todayEpoch,
      );
      store.installments[1] = Installment(
        id: 1,
        planId: 1,
        installmentNumber: 1,
        dueDate: todayEpoch,
        amount: 1000000,
      );
      store.bills[1] = RecurringBill(
        id: 1,
        title: 'اجاره مغازه',
        defaultAmount: 3000000,
        billingCycle: 'MONTHLY',
        dueDayOfMonth: 1,
        reminderDaysJson: '[1,0]',
        startDate: todayEpoch,
        personId: personId,
        createdAt: todayEpoch,
      );
      store.occurrences[1] = BillOccurrence(
        id: 1,
        billId: 1,
        periodKey: '1405-01',
        dueDate: todayEpoch,
        expectedAmount: 3000000,
        status: 'PENDING',
      );
      store.cheques[1] = Cheque(
        id: 1,
        type: 'RECEIVED',
        amount: 4500000,
        dueDate: todayEpoch,
        bankName: 'پاسارگاد',
        status: 'PENDING',
        personId: personId,
      );

      final detail =
          (await getPersonDetailUseCase(personId) as Success<PersonDetailEntity>)
              .data;
      expect(detail.openEntries, isEmpty);
      expect(detail.netBalance, 0);
      expect(detail.linkedPlans.single.remainingAmount, 1000000);
      expect(detail.linkedBills.single.pendingCount, 1);
      expect(detail.linkedCheques.single.bankName, 'پاسارگاد');
    });
  });

  group('Person Reminders & Dashboard Safe-to-Spend D_persons', () {
    test('PersonReminderSchedulerImpl schedules scoped IDs [2100000000..2140000000)', () async {
      final adapter = _FakeNotificationAdapter();
      final notifService = NotificationService(adapter: adapter);
      final scheduler = PersonReminderSchedulerImpl(notifService);
      final syncUseCase = SyncPersonRemindersUseCase(repository, scheduler);

      final pId = (await createPersonUseCase(
        const CreatePersonParams(name: 'کریم'),
      ) as Success<int>)
          .data;
      final today = JalaliDateUtils.todayJalali();
      final dueSoon = JalaliDateUtils.addDays(today, 3);
      final dueFar = JalaliDateUtils.addDays(today, 80); // Outside 45-day window

      await createEntryUseCase(
        CreatePersonEntryParams(
          personId: pId,
          type: PersonEntryType.debtIncrease,
          amount: 1200000,
          title: 'وعده نزدیک',
          entryDate: JalaliDateUtils.epochFromJalali(today),
          dueDate: JalaliDateUtils.epochFromJalali(dueSoon),
        ),
      );
      await createEntryUseCase(
        CreatePersonEntryParams(
          personId: pId,
          type: PersonEntryType.creditIncrease,
          amount: 900000,
          title: 'وعده دور',
          entryDate: JalaliDateUtils.epochFromJalali(today),
          dueDate: JalaliDateUtils.epochFromJalali(dueFar),
        ),
      );

      final res = await syncUseCase();
      expect(res, isA<Success<void>>());
      expect(adapter.pending.keys, isNotEmpty);
      for (final entry in adapter.pending.entries) {
        expect(entry.key, greaterThanOrEqualTo(2100000000));
        expect(entry.key, lessThan(2140000000));
        expect(entry.value.payload, 'person:$pId');
      }
    });

    test(
      'PersonEntryType.creatableTypes excludes paymentMade & paymentReceived and uses ثبت بدهی / ثبت بستانکاری',
      () {
        expect(
          PersonEntryType.creatableTypes,
          const [PersonEntryType.debtIncrease, PersonEntryType.creditIncrease],
        );
        expect(PersonEntryType.debtIncrease.label, 'ثبت بدهی');
        expect(PersonEntryType.creditIncrease.label, 'ثبت بستانکاری');
        expect(PersonEntryType.paymentMade.label, 'تسویه بدهی');
        expect(PersonEntryType.paymentReceived.label, 'تسویه طلب');
        expect(PersonEntryType.paymentMade.isSettlement, isTrue);
        expect(PersonEntryType.paymentReceived.isSettlement, isTrue);
        expect(PersonEntryType.debtIncrease.isSettlement, isFalse);
      },
    );

    test(
      'Per-item settlement (targetEntryId) tracks settledAmount/remainingAmount per entry and updates account & net balance immediately',
      () async {
        final todayEpoch = JalaliDateUtils.epochFromJalali(
          JalaliDateUtils.todayJalali(),
        );
        final pId = (await createPersonUseCase(
          const CreatePersonParams(name: 'رضا'),
        ) as Success<int>)
            .data;

        final itemAId = (await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pId,
            type: PersonEntryType.debtIncrease,
            amount: 6000000,
            title: 'بدهی خرید اول',
            entryDate: todayEpoch,
          ),
        ) as Success<int>)
            .data;
        final itemBId = (await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pId,
            type: PersonEntryType.debtIncrease,
            amount: 4000000,
            title: 'بدهی خرید دوم',
            entryDate: todayEpoch,
          ),
        ) as Success<int>)
            .data;

        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pId,
            type: PersonEntryType.paymentMade,
            amount: 2500000,
            title: 'تسویه بخشی: بدهی خرید اول',
            entryDate: todayEpoch,
            accountId: 1,
            targetEntryId: itemAId,
          ),
        );

        var detail =
            (await getPersonDetailUseCase(pId) as Success<PersonDetailEntity>)
                .data;
        var entryA = detail.openEntries.firstWhere((e) => e.id == itemAId);
        var entryB = detail.openEntries.firstWhere((e) => e.id == itemBId);
        expect(entryA.settledAmount, 2500000);
        expect(entryA.remainingAmount, 3500000);
        expect(entryA.hasPartialSettlement, isTrue);
        expect(entryA.isItemSettled, isFalse);
        expect(entryB.settledAmount, 0);
        expect(entryB.remainingAmount, 4000000);
        expect(detail.netBalance, -7500000);
        expect(store.accounts[1]!.currentBalance, 47500000);

        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pId,
            type: PersonEntryType.paymentMade,
            amount: 3500000,
            title: 'تسویه کامل: بدهی خرید اول',
            entryDate: todayEpoch,
            accountId: 1,
            targetEntryId: itemAId,
          ),
        );

        detail =
            (await getPersonDetailUseCase(pId) as Success<PersonDetailEntity>)
                .data;
        entryA = detail.openEntries.firstWhere((e) => e.id == itemAId);
        expect(entryA.settledAmount, 6000000);
        expect(entryA.remainingAmount, 0);
        expect(entryA.isItemSettled, isTrue);
        expect(detail.netBalance, -4000000);
        expect(store.accounts[1]!.currentBalance, 44000000);
      },
    );

    test(
      'Registering person debt does NOT deduct from Safe-to-Spend; settling immediately updates net debt, account balance & Safe-to-Spend',
      () async {
        Get.testMode = true;
        addTearDown(Get.reset);

        final today = JalaliDateUtils.todayJalali();
        final todayEpoch = JalaliDateUtils.epochFromJalali(today);
        final nextMonth = JalaliDateUtils.addMonthsWithClamping(today, 2);
        final nextMonthEpoch = JalaliDateUtils.epochFromJalali(nextMonth);

        // Person A: debt 2M + future debt 5M = 7M total debt
        final pA = (await createPersonUseCase(
          const CreatePersonParams(name: 'الف', includeInNetWorth: true),
        ) as Success<int>)
            .data;
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pA,
            type: PersonEntryType.debtIncrease,
            amount: 2000000,
            title: 'بدهی جاری',
            entryDate: todayEpoch,
            dueDate: todayEpoch,
          ),
        );
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pA,
            type: PersonEntryType.debtIncrease,
            amount: 5000000,
            title: 'بدهی دو ماه بعد',
            entryDate: todayEpoch,
            dueDate: nextMonthEpoch,
          ),
        );

        // Person B: includeInNetWorth=false, debt 3M
        final pB = (await createPersonUseCase(
          const CreatePersonParams(name: 'ب', includeInNetWorth: false),
        ) as Success<int>)
            .data;
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pB,
            type: PersonEntryType.debtIncrease,
            amount: 3000000,
            title: 'بدهی غیرموثر',
            entryDate: todayEpoch,
          ),
        );

        // Person C: includeInNetWorth=true, receivable +4M
        final pC = (await createPersonUseCase(
          const CreatePersonParams(name: 'ج', includeInNetWorth: true),
        ) as Success<int>)
            .data;
        await createEntryUseCase(
          CreatePersonEntryParams(
            personId: pC,
            type: PersonEntryType.creditIncrease,
            amount: 4000000,
            title: 'طلب از ج',
            entryDate: todayEpoch,
          ),
        );

        final fakeAccountDs = _FakeAccountLocalDataSource(store);
        final accountRepo = AccountRepositoryImpl(fakeAccountDs);
        final dashRepo = DashboardRepositoryImpl(
          accountLocalDataSource: fakeAccountDs,
          installmentLocalDataSource: _EmptyInstallmentLocalDataSource(),
          personLocalDataSource: localDataSource,
        );

        final accountsCtrl = Get.put(
          AccountsController(
            getAllAccountsUseCase: GetAllAccountsUseCase(accountRepo),
            createAccountUseCase: CreateAccountUseCase(accountRepo),
          ),
        );
        final dashCtrl = Get.put(
          DashboardController(
            getDashboardSummaryUseCase: GetDashboardSummaryUseCase(dashRepo),
            themeService: ThemeService(),
          ),
        );
        final personsCtrl = Get.put(
          PersonsController(
            getAllPersonsUseCase: getAllPersonsUseCase,
            createPersonUseCase: createPersonUseCase,
            updatePersonUseCase: updatePersonUseCase,
            deletePersonUseCase: deletePersonUseCase,
            createPersonEntryUseCase: createEntryUseCase,
            closeSettlementPeriodUseCase: closeSettlementUseCase,
            getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
            imageStorageService: imageSpy,
          ),
        );
        final detailCtrl = Get.put(
          PersonDetailController(
            getPersonDetailUseCase: getPersonDetailUseCase,
            updatePersonUseCase: updatePersonUseCase,
            deletePersonUseCase: deletePersonUseCase,
            createEntryUseCase: createEntryUseCase,
            updateEntryUseCase: updateEntryUseCase,
            deleteEntryUseCase: deleteEntryUseCase,
            closeSettlementUseCase: closeSettlementUseCase,
            reopenSettlementUseCase: reopenSettlementUseCase,
            getActiveAccountsUseCase: GetActiveAccountsUseCase(accountRepo),
            imageStorageService: imageSpy,
            initialPersonId: pA,
          ),
        );

        await accountsCtrl.loadAccounts();
        await dashCtrl.loadSummary();
        await personsCtrl.loadPersons();
        await detailCtrl.loadDetail();

        // Registering debts must NOT deduct from Safe-to-Spend!
        expect(dashCtrl.summary.value.totalBalance, 70000000);
        expect(dashCtrl.summary.value.monthlyPersonsDebtCommitment, 0);
        expect(dashCtrl.summary.value.monthlyObligations, 0);
        expect(dashCtrl.summary.value.safeToSpend, 70000000);
        expect(dashCtrl.summary.value.totalReceivableFromPersons, 4000000);
        expect(dashCtrl.summary.value.totalDebtToPersons, 10000000);

        // Partial settlement from PersonsController with linked bank account (2.5M)
        final settlePartialRes = await personsCtrl.settlePerson(
          personId: pA,
          type: PersonEntryType.paymentMade,
          amount: 2500000,
          title: 'تسویه بخشی از بدهی',
          entryDate: todayEpoch,
          accountId: 1,
        );
        expect(settlePartialRes, isA<Success<void>>());
        await Future<void>.delayed(Duration.zero);

        expect(
          personsCtrl.persons.firstWhere((p) => p.id == pA).netBalance,
          -4500000,
        );
        expect(personsCtrl.totalDebt, 7500000);
        expect(
          accountsCtrl.accounts.firstWhere((a) => a.id == 1).currentBalance,
          47500000,
        );
        expect(dashCtrl.summary.value.totalBalance, 67500000);
        expect(dashCtrl.summary.value.safeToSpend, 67500000);
        expect(dashCtrl.summary.value.totalDebtToPersons, 7500000);
        expect(detailCtrl.detail.value?.netBalance, -4500000);

        // Full remaining settlement from PersonDetailController + close period (4.5M)
        final settleFullRes = await detailCtrl.saveSettlement(
          type: PersonEntryType.paymentMade,
          amount: 4500000,
          title: 'تسویه کامل بدهی',
          entryDate: todayEpoch,
          accountId: 1,
          closePeriodAfterSettle: true,
        );
        expect(settleFullRes, isA<Success<void>>());
        await Future<void>.delayed(Duration.zero);

        expect(
          personsCtrl.persons.firstWhere((p) => p.id == pA).netBalance,
          0,
        );
        expect(detailCtrl.detail.value?.openEntries, isEmpty);
        expect(detailCtrl.detail.value?.closedPeriods.length, 1);
        expect(
          accountsCtrl.accounts.firstWhere((a) => a.id == 1).currentBalance,
          43000000,
        );
        expect(dashCtrl.summary.value.totalBalance, 63000000);
        expect(dashCtrl.summary.value.safeToSpend, 63000000);
        expect(dashCtrl.summary.value.totalDebtToPersons, 3000000);
      },
    );
  });

  group('PDF Statement Export', () {
    test('generates non-empty valid PDF bytes with Persian fonts', () async {
      final pId = (await createPersonUseCase(
        const CreatePersonParams(
          name: 'مشتری نمونه',
          phone: '09121112233',
          cardNumber: '6037991122334455',
        ),
      ) as Success<int>)
          .data;
      final todayEpoch = JalaliDateUtils.epochFromJalali(
        JalaliDateUtils.todayJalali(),
      );
      await createEntryUseCase(
        CreatePersonEntryParams(
          personId: pId,
          type: PersonEntryType.creditIncrease,
          amount: 1500000,
          title: 'فاکتور خرید کالا',
          entryDate: todayEpoch,
          trackingCode: '445566',
          items: const [
            PersonEntryItemEntity(itemTitle: 'کالای اول', itemAmount: 1000000),
            PersonEntryItemEntity(itemTitle: 'کالای دوم', itemAmount: 500000),
          ],
        ),
      );

      final detail =
          (await getPersonDetailUseCase(pId) as Success<PersonDetailEntity>)
              .data;
      final bytes = await PersonStatementExporter.buildReportBytes(detail);
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('GetX Bindings DI Resolution', () {
    tearDown(() {
      Get.reset();
    });

    test('PersonsBinding and PersonDetailBinding resolve controllers cleanly', () {
      Get.testMode = true;
      Get.put<PersonLocalDataSource>(localDataSource);
      Get.put<AccountLocalDataSource>(_FakeAccountLocalDataSource(store));
      Get.put<ImageStorageService>(imageSpy);
      Get.put<NotificationService>(
        NotificationService(adapter: _FakeNotificationAdapter()),
      );

      PersonsBinding().dependencies();
      expect(Get.find<PersonsController>(), isA<PersonsController>());

      PersonDetailBinding().dependencies();
      expect(Get.find<PersonDetailController>(), isA<PersonDetailController>());
    });
  });
}
