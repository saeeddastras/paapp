import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';
import 'package:paapp/features/accounts/data/datasources/account_dao.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/create_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_account_monthly_report_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_all_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_accounts_order_usecase.dart';
import 'package:paapp/features/accounts/presentation/bindings/account_detail_binding.dart';
import 'package:paapp/features/accounts/presentation/bindings/accounts_binding.dart';
import 'package:paapp/features/accounts/presentation/controllers/account_detail_controller.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:paapp/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_dao.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/data/models/discovered_bank_sender.dart';
import 'package:paapp/features/sms_sync/data/models/sms_sync_state.dart';
import 'package:paapp/features/sms_sync/data/repositories/sms_sync_repository_impl.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_message_entity.dart';
import 'package:paapp/features/sms_sync/domain/usecases/sync_bank_balances_from_sms_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

class _InMemoryAccountStore {
  int accountSeq = 0;
  int txSeq = 0;
  final Map<int, Account> accounts = {};
  final List<AccountTransaction> transactions = [];
  final Map<int, DiscoveredBankSender> senders = {};
  SmsSyncState? syncState;
}

class _InMemoryAccountDao extends AccountDao {
  final _InMemoryAccountStore store;

  _InMemoryAccountDao(this.store);

  @override
  Future<List<Account>> getAllAccounts() async {
    final list = store.accounts.values.toList()
      ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return list;
  }

  @override
  Future<List<Account>> getActiveAccounts() async {
    final list = store.accounts.values.where((a) => !a.isArchived).toList()
      ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    return list;
  }

  @override
  Future<Account?> getAccountById(int id) async => store.accounts[id];

  @override
  Future<int> insertAccount(Account account) async {
    final id = account.id ?? ++store.accountSeq;
    if (id > store.accountSeq) store.accountSeq = id;
    store.accounts[id] = Account(
      id: id,
      name: account.name,
      cardNumber: account.cardNumber,
      initialBalance: account.initialBalance,
      currentBalance: account.currentBalance,
      colorHex: account.colorHex,
      includeInTotal: account.includeInTotal,
      isArchived: account.isArchived,
      isManual: account.isManual,
      syncFromSms: account.syncFromSms,
      sortOrder: account.sortOrder,
      bankKey: account.bankKey,
      accountIdentifier: account.accountIdentifier,
      lastSmsSyncEpoch: account.lastSmsSyncEpoch,
    );
    return id;
  }

  @override
  Future<void> updateAccount(Account account) async {
    store.accounts[account.id!] = account;
  }

  @override
  Future<void> updateAccountSortOrder(int accountId, int sortOrder) async {
    final existing = store.accounts[accountId];
    if (existing == null) return;
    store.accounts[accountId] = Account(
      id: existing.id,
      name: existing.name,
      cardNumber: existing.cardNumber,
      initialBalance: existing.initialBalance,
      currentBalance: existing.currentBalance,
      colorHex: existing.colorHex,
      includeInTotal: existing.includeInTotal,
      isArchived: existing.isArchived,
      isManual: existing.isManual,
      syncFromSms: existing.syncFromSms,
      sortOrder: sortOrder,
      bankKey: existing.bankKey,
      accountIdentifier: existing.accountIdentifier,
      lastSmsSyncEpoch: existing.lastSmsSyncEpoch,
    );
  }

  @override
  Future<void> deleteAccountById(int id) async {
    store.accounts.remove(id);
  }

  @override
  Future<int?> countTransactionsForAccount(int accountId) async {
    return store.transactions
        .where((t) => t.accountId == accountId || t.toAccountId == accountId)
        .length;
  }

  @override
  Future<List<AccountTransaction>> getAccountTransactionsSince(
    int accountId,
    int sinceEpoch,
  ) async {
    return store.transactions
        .where(
          (t) =>
              (t.accountId == accountId || t.toAccountId == accountId) &&
              t.dateEpoch >= sinceEpoch,
        )
        .toList()
      ..sort((a, b) => b.dateEpoch.compareTo(a.dateEpoch));
  }

  @override
  Future<List<Category>> getAllCategories() async => const [];

  @override
  Future<int> insertCategory(Category category) async => 1;

  @override
  Future<List<AccountTransaction>> getAllTransactions() async =>
      List<AccountTransaction>.from(store.transactions);

  @override
  Future<int> insertTransaction(AccountTransaction transaction) async {
    final id = ++store.txSeq;
    store.transactions.add(transaction);
    return id;
  }
}

class _InMemorySmsDao extends SmsSyncDao {
  final _InMemoryAccountStore store;
  int senderSeq = 0;

  _InMemorySmsDao(this.store);

  @override
  Future<SmsSyncState?> getSmsSyncState() async => store.syncState;

  @override
  Future<void> upsertSmsSyncState(SmsSyncState state) async {
    store.syncState = state;
  }

  @override
  Future<List<DiscoveredBankSender>> getAllDiscoveredSenders() async =>
      store.senders.values.toList();

  @override
  Future<DiscoveredBankSender?> findDiscoveredSenderByAddress(
    String senderAddress,
  ) async {
    for (final s in store.senders.values) {
      if (s.senderAddress == senderAddress) return s;
    }
    return null;
  }

  @override
  Future<int> insertDiscoveredSender(DiscoveredBankSender sender) async {
    final id = ++senderSeq;
    store.senders[id] = DiscoveredBankSender(
      id: id,
      senderAddress: sender.senderAddress,
      bankKey: sender.bankKey,
      bankDisplayName: sender.bankDisplayName,
      lastSeenEpoch: sender.lastSeenEpoch,
    );
    return id;
  }

  @override
  Future<void> updateDiscoveredSender(DiscoveredBankSender sender) async {
    store.senders[sender.id!] = sender;
  }

  @override
  Future<List<Account>> getActiveAccounts() async =>
      store.accounts.values.where((a) => !a.isArchived).toList();

  @override
  Future<void> clearSmsSyncState() async {
    store.syncState = null;
  }

  @override
  Future<void> clearDiscoveredSenders() async {
    store.senders.clear();
  }

  @override
  Future<void> deleteNonManualAccountsWithoutTransactions() async {
    store.accounts.removeWhere(
      (id, acc) =>
          !acc.isManual &&
          !store.transactions.any(
            (t) => t.accountId == id || t.toAccountId == id,
          ),
    );
  }

  @override
  Future<void> clearNonManualAccountsSyncEpoch() async {
    for (final entry in store.accounts.entries.toList()) {
      final a = entry.value;
      if (a.isManual) continue;
      store.accounts[entry.key] = Account(
        id: a.id,
        name: a.name,
        cardNumber: a.cardNumber,
        initialBalance: a.initialBalance,
        currentBalance: a.currentBalance,
        colorHex: a.colorHex,
        includeInTotal: a.includeInTotal,
        isArchived: a.isArchived,
        isManual: a.isManual,
        syncFromSms: a.syncFromSms,
        sortOrder: a.sortOrder,
        bankKey: a.bankKey,
        accountIdentifier: a.accountIdentifier,
        lastSmsSyncEpoch: null,
      );
    }
  }

  @override
  Future<int> insertAccount(Account account) async {
    final id = ++store.accountSeq;
    store.accounts[id] = Account(
      id: id,
      name: account.name,
      cardNumber: account.cardNumber,
      initialBalance: account.initialBalance,
      currentBalance: account.currentBalance,
      colorHex: account.colorHex,
      includeInTotal: account.includeInTotal,
      isArchived: account.isArchived,
      isManual: account.isManual,
      syncFromSms: account.syncFromSms,
      sortOrder: account.sortOrder,
      bankKey: account.bankKey,
      accountIdentifier: account.accountIdentifier,
      lastSmsSyncEpoch: account.lastSmsSyncEpoch,
    );
    return id;
  }

  @override
  Future<void> updateAccount(Account account) async {
    store.accounts[account.id!] = account;
  }
}

class _FakeSmsInbox implements SmsInboxDataSource {
  @override
  bool isSupported = true;
  bool granted = true;
  List<SmsMessageEntity> messages;

  _FakeSmsInbox({this.messages = const []});

  List<SmsMessageEntity> _filtered(int sinceEpoch) {
    return messages.where((m) => m.receivedAtEpoch >= sinceEpoch).toList()
      ..sort((a, b) => b.receivedAtEpoch.compareTo(a.receivedAtEpoch));
  }

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<int> countCandidateInboxMessages({int sinceEpoch = 0}) async =>
      granted ? _filtered(sinceEpoch).length : 0;

  @override
  Future<SmsInboxBatchResult> readCandidateInboxBatch({
    int sinceEpoch = 0,
    int offset = 0,
    int limit = 100,
  }) async {
    if (!granted) return const SmsInboxBatchResult.empty();
    final all = _filtered(sinceEpoch);
    final end = math.min(offset + limit, all.length);
    return SmsInboxBatchResult(
      messages: offset >= all.length ? const [] : all.sublist(offset, end),
      nextOffset: end,
      totalCount: all.length,
      hasMore: end < all.length,
    );
  }
}

Widget _wrapTestApp(Widget home) {
  return GetMaterialApp(
    locale: const Locale('fa', 'IR'),
    fallbackLocale: const Locale('fa', 'IR'),
    supportedLocales: const [Locale('fa', 'IR')],
    localizationsDelegates: const [
      PersianMaterialLocalizations.delegate,
      PersianCupertinoLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    theme: AppTheme.light,
    builder: (context, child) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: home,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppTheme.init(isDarkMode: false);
  });

  setUp(() {
    Get.testMode = true;
    Get.put<ThemeService>(ThemeService());
  });

  tearDown(() {
    Get.reset();
  });

  group('Account CRUD & 1-Month Report UseCases', () {
    test('updates account, deletes unused account, and blocks deleting account with transactions', () async {
      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);
      final localDs = AccountLocalDataSource(accountDao);
      final repo = AccountRepositoryImpl(localDs);

      final unusedId = await accountDao.insertAccount(
        const Account(
          name: 'بانک سینا',
          initialBalance: 1000000,
          currentBalance: 1000000,
          colorHex: '#1E88E5',
        ),
      );
      final usedId = await accountDao.insertAccount(
        const Account(
          name: 'بانک ملت',
          initialBalance: 5000000,
          currentBalance: 5000000,
          colorHex: '#C62828',
        ),
      );
      await accountDao.insertTransaction(
        AccountTransaction(
          id: 1,
          accountId: usedId,
          type: 'EXPENSE',
          amount: 200000,
          dateEpoch: DateTime.now().millisecondsSinceEpoch,
        ),
      );

      final updateUseCase = UpdateAccountUseCase(repo);
      final deleteUseCase = DeleteAccountUseCase(repo);

      final updateRes = await updateUseCase(
        AccountEntity(
          id: unusedId,
          name: 'بانک سینا ویرایش‌شده',
          cardNumber: '6393461012345678',
          initialBalance: 1000000,
          currentBalance: 2500000,
          includeInTotal: false,
        ),
      );
      expect(updateRes, isA<Success<void>>());
      final fetched = await accountDao.getAccountById(unusedId);
      expect(fetched?.name, 'بانک سینا ویرایش‌شده');
      expect(fetched?.currentBalance, 2500000);
      expect(fetched?.includeInTotal, isFalse);

      // Deleting unused account succeeds
      final delUnused = await deleteUseCase(unusedId);
      expect(delUnused, isA<Success<void>>());
      expect(await accountDao.getAccountById(unusedId), isNull);

      // Deleting account with transactions fails cleanly
      final delUsed = await deleteUseCase(usedId);
      expect(delUsed, isA<Err<void>>());
      expect(await accountDao.getAccountById(usedId), isNotNull);
    });

    test('computes 30-day deposit & withdrawal report combining SMS and local transactions', () async {
      final now = DateTime.now();
      final twoDaysAgo = now.subtract(const Duration(days: 2)).millisecondsSinceEpoch;
      final fiveDaysAgo = now.subtract(const Duration(days: 5)).millisecondsSinceEpoch;
      final tenDaysAgo = now.subtract(const Duration(days: 10)).millisecondsSinceEpoch;
      final fortyDaysAgo = now.subtract(const Duration(days: 40)).millisecondsSinceEpoch;

      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);
      final smsDao = _InMemorySmsDao(store);

      final accountId = await accountDao.insertAccount(
        const Account(
          name: 'اقتصاد نوین (۶۲۳۶)',
          initialBalance: 10000000,
          currentBalance: 12000000,
          colorHex: '#1E88E5',
          bankKey: 'EGHTESAD_NOVIN',
          accountIdentifier: '6236',
        ),
      );

      await accountDao.insertTransaction(
        AccountTransaction(
          id: 1,
          accountId: accountId,
          type: 'INCOME',
          amount: 1000000,
          dateEpoch: fiveDaysAgo,
          note: 'پاداش پروژه',
        ),
      );

      final inbox = _FakeSmsInbox(
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: 'ENBank',
            body:
                'واريز:\u202A1808-444-6286236-1\u202C\n+4,500,000ريال\nمانده:79,174,047ريال',
            receivedAtEpoch: twoDaysAgo,
          ),
          SmsMessageEntity(
            id: 2,
            sender: 'ENBank',
            body:
                'برداشت:\u202A1808-444-6286236-1\u202C\n-3,500,000\nمانده:74,674,047',
            receivedAtEpoch: tenDaysAgo,
          ),
          // Different account of same bank should be excluded
          SmsMessageEntity(
            id: 3,
            sender: 'ENBank',
            body:
                'برداشت:\u202A1808-444-9999999-1\u202C\n-5,000,000\nمانده:10,000,000',
            receivedAtEpoch: twoDaysAgo,
          ),
          // Older than 30 days should be excluded
          SmsMessageEntity(
            id: 4,
            sender: 'ENBank',
            body:
                'واريز:\u202A1808-444-6286236-1\u202C\n+9,000,000ريال\nمانده:50,000,000ريال',
            receivedAtEpoch: fortyDaysAgo,
          ),
        ],
      );

      final repo = AccountRepositoryImpl(
        AccountLocalDataSource(accountDao),
        smsInboxDataSource: inbox,
        smsSyncLocalDataSource: SmsSyncLocalDataSource(smsDao),
      );
      final reportUseCase = GetAccountMonthlyReportUseCase(repo);

      final res = await reportUseCase(accountId, days: 30);
      expect(res, isA<Success>());
      final report = (res as Success).data;

      // SMS deposit (450,000 T) + local income (1,000,000 T) = 1,450,000 T
      expect(report.totalDepositsToman, 1450000);
      // SMS withdrawal (350,000 T)
      expect(report.totalWithdrawalsToman, 350000);
      expect(report.netChangeToman, 1100000);
      expect(report.depositCount, 2);
      expect(report.withdrawalCount, 1);
      expect(report.transactions.length, 3);
    });
  });

  group('AccountsScreen & AccountDetailScreen Widget Flows', () {
    testWidgets('supports update-mode 7d rule, destructive rebuild from SMS, multi-select delete, and delete-all', (tester) async {
      tester.view.physicalSize = const Size(384, 856);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nowEpoch = DateTime.now().millisecondsSinceEpoch;
      const dayMs = 24 * 60 * 60 * 1000;
      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);
      final smsDao = _InMemorySmsDao(store);
      final mellatId = await accountDao.insertAccount(
        const Account(
          name: 'بانک ملت قدیمی',
          cardNumber: '6104****5678',
          initialBalance: 1000000,
          currentBalance: 1000000,
          colorHex: '#C62828',
          isManual: false,
          syncFromSms: true,
          bankKey: 'MELLAT',
          accountIdentifier: '5678',
        ),
      );

      final inbox = _FakeSmsInbox(
        messages: [
          SmsMessageEntity(
            id: 9,
            sender: '9830007777',
            body: 'بانک ملت\nواریز به کارت 6104****5678\nمبلغ: 5,000,000 ریال\nمانده: 45,000,000 ریال',
            receivedAtEpoch: nowEpoch - (12 * dayMs),
          ),
          SmsMessageEntity(
            id: 10,
            sender: 'BLU',
            body: 'بلوبانک\nواریز 1,000,000 تومان\nموجودی: 15,000,000 تومان',
            receivedAtEpoch: nowEpoch - (2 * dayMs),
          ),
          SmsMessageEntity(
            id: 11,
            sender: 'Sina Bank',
            body: 'بانک سینا\nواریز به حساب 9453\nمبلغ: 2,000,000 ریال\nمانده: 20,000,000 ریال',
            receivedAtEpoch: nowEpoch - (20 * dayMs),
          ),
        ],
      );

      final repo = AccountRepositoryImpl(
        AccountLocalDataSource(accountDao),
        smsInboxDataSource: inbox,
        smsSyncLocalDataSource: SmsSyncLocalDataSource(smsDao),
      );
      final syncService = SmsBalanceSyncService(
        syncUseCase: SyncBankBalancesFromSmsUseCase(
          SmsSyncRepositoryImpl(
            smsInboxDataSource: inbox,
            localDataSource: SmsSyncLocalDataSource(smsDao),
          ),
        ),
      );

      final controller = AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(repo),
        createAccountUseCase: CreateAccountUseCase(repo),
        updateAccountUseCase: UpdateAccountUseCase(repo),
        updateAccountsOrderUseCase: UpdateAccountsOrderUseCase(repo),
        deleteAccountUseCase: DeleteAccountUseCase(repo),
        deleteAccountsUseCase: DeleteAccountsUseCase(repo),
        smsBalanceSyncService: syncService,
      );
      Get.put(controller);

      await tester.pumpWidget(_wrapTestApp(const AccountsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('بانک ملت قدیمی'), findsOneWidget);

      // Add manual account via + chooser -> افزودن دستی
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.addAccountManual), findsOneWidget);
      expect(find.text(AppStrings.addAccountFromSms), findsOneWidget);
      await tester.tap(find.text(AppStrings.addAccountManual));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'کیف پول دستی');
      await tester.tap(find.text(AppStrings.save));
      await tester.pumpAndSettle();
      expect(find.text('کیف پول دستی'), findsOneWidget);

      // Edit SMS account name to custom name
      await tester.tap(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'کارت حقوقی ملت');
      await tester.tap(find.text(AppStrings.save));
      await tester.pumpAndSettle();
      expect(find.text('کارت حقوقی ملت'), findsOneWidget);

      // 1) Update from SMS button: keeps custom name, updates kept account, adds recent (<7d) BLU, ignores >7d Sina
      await tester.tap(find.byIcon(Icons.sync_rounded));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(find.text('کارت حقوقی ملت'), findsOneWidget);
      expect(find.text('کیف پول دستی'), findsOneWidget);
      expect(find.text('بلوبانک'), findsOneWidget);
      expect(find.textContaining('سینا'), findsNothing);
      expect((await accountDao.getAccountById(mellatId))?.currentBalance, 4500000);

      // 2) Tap + -> افزودن از پیامک‌ها -> clears non-manual accounts & rebuilds all (including Sina!)
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.addAccountFromSms));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.accountResyncConfirmTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.confirm));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(find.text('کیف پول دستی'), findsOneWidget);
      expect(find.textContaining('سینا'), findsOneWidget);
      expect(find.text('بلوبانک'), findsOneWidget);
      expect(controller.accounts.length, 4);

      // 3) Multi-select delete: open bulk menu -> حذف چندتایی -> select 2 accounts -> delete selected
      await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.multiSelectDeleteOption));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deleteSelectedAccounts), findsOneWidget);

      await tester.tap(find.byType(Checkbox).at(0));
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.deleteSelectedAccounts));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deleteSelectedAccountsTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.delete));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();
      expect(controller.accounts.length, 2);

      // 4) Delete all remaining accounts via bulk menu -> حذف همه حساب‌ها
      await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.deleteAllAccountsOption));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deleteAllAccountsTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.delete));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(controller.accounts, isEmpty);
      expect(find.text('حساب بانکی ثبت نشده است'), findsOneWidget);
    });

    testWidgets('AccountDetailScreen filters 1-month deposits & withdrawals cleanly', (tester) async {
      tester.view.physicalSize = const Size(384, 856);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now().millisecondsSinceEpoch;
      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);
      final smsDao = _InMemorySmsDao(store);

      final accId = await accountDao.insertAccount(
        const Account(
          name: 'بانک سینا (۹۴۵۳)',
          initialBalance: 10000000,
          currentBalance: 14299014,
          colorHex: '#1E88E5',
          bankKey: 'SINA',
          accountIdentifier: '9453',
        ),
      );

      final inbox = _FakeSmsInbox(
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: 'Sina Bank',
            body:
                'بانک سينا\nواریز به \u202A226-12-4549453-1\u202C\nمبلغ 20,000,000 ريال\nمانده 142,990,140 ريال',
            receivedAtEpoch: now - 100000,
          ),
          SmsMessageEntity(
            id: 2,
            sender: 'Sina Bank',
            body:
                'بانک سينا\nبرداشت از \u202A226-12-4549453-1\u202C\nمبلغ 5,000,000 ريال\nمانده 122,990,140 ريال',
            receivedAtEpoch: now - 200000,
          ),
        ],
      );

      final repo = AccountRepositoryImpl(
        AccountLocalDataSource(accountDao),
        smsInboxDataSource: inbox,
        smsSyncLocalDataSource: SmsSyncLocalDataSource(smsDao),
      );

      Get.put(
        AccountDetailController(
          getMonthlyReportUseCase: GetAccountMonthlyReportUseCase(repo),
          updateAccountUseCase: UpdateAccountUseCase(repo),
          deleteAccountUseCase: DeleteAccountUseCase(repo),
          initialAccountId: accId,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(const AccountDetailScreen()));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.monthlyReportTitle), findsOneWidget);
      expect(find.text('واریز به حساب'), findsOneWidget);
      expect(find.text('برداشت از حساب'), findsOneWidget);

      // Filter deposits only
      await tester.tap(find.text(AppStrings.filterDeposits));
      await tester.pumpAndSettle();
      expect(find.text('واریز به حساب'), findsOneWidget);
      expect(find.text('برداشت از حساب'), findsNothing);

      // Filter withdrawals only
      await tester.tap(find.text(AppStrings.filterWithdrawals));
      await tester.pumpAndSettle();
      expect(find.text('واریز به حساب'), findsNothing);
      expect(find.text('برداشت از حساب'), findsOneWidget);
    });

    test('AccountsBinding and AccountDetailBinding resolve controllers cleanly', () {
      final store = _InMemoryAccountStore();
      final fakeDb = _FakeAppDatabase(_InMemoryAccountDao(store));
      Get.put<AppDatabase>(fakeDb);

      AccountsBinding().dependencies();
      expect(Get.find<AccountsController>(), isA<AccountsController>());

      AccountDetailBinding().dependencies();
      expect(
        Get.find<AccountDetailController>(),
        isA<AccountDetailController>(),
      );
    });

    testWidgets('places >180d inactive accounts at bottom of list with a distinct badge', (tester) async {
      tester.view.physicalSize = const Size(384, 856);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final recentEpoch = now.subtract(const Duration(days: 5)).millisecondsSinceEpoch;
      final staleEpoch = now.subtract(const Duration(days: 220)).millisecondsSinceEpoch;

      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);

      // Seed active account FIRST (id=1), inactive account SECOND (id=2 -> would be on top by id DESC if unsorted)
      await accountDao.insertAccount(
        Account(
          name: 'حساب فعال اخیر',
          initialBalance: 5000000,
          currentBalance: 5000000,
          colorHex: '#1E88E5',
          isManual: false,
          syncFromSms: true,
          bankKey: 'SINA',
          lastSmsSyncEpoch: recentEpoch,
        ),
      );
      await accountDao.insertAccount(
        Account(
          name: 'حساب راکد قدیمی',
          initialBalance: 100000,
          currentBalance: 100000,
          colorHex: '#1565C0',
          isManual: false,
          syncFromSms: true,
          bankKey: 'MELLI',
          lastSmsSyncEpoch: staleEpoch,
        ),
      );
      await accountDao.insertAccount(
        const Account(
          name: 'کیف پول دستی',
          initialBalance: 200000,
          currentBalance: 200000,
          colorHex: '#2E7D32',
          isManual: true,
        ),
      );

      final repo = AccountRepositoryImpl(AccountLocalDataSource(accountDao));
      final controller = AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(repo),
        createAccountUseCase: CreateAccountUseCase(repo),
        updateAccountUseCase: UpdateAccountUseCase(repo),
        deleteAccountUseCase: DeleteAccountUseCase(repo),
      );
      Get.put(controller);

      await tester.pumpWidget(_wrapTestApp(const AccountsScreen()));
      await tester.pumpAndSettle();

      // Badge appears exactly once (for the >180d account only)
      expect(find.text(AppStrings.accountInactiveBadge), findsOneWidget);

      // Inactive account must be positioned below both active & manual accounts
      final activeTop = tester.getTopLeft(find.text('حساب فعال اخیر')).dy;
      final manualTop = tester.getTopLeft(find.text('کیف پول دستی')).dy;
      final inactiveTop = tester.getTopLeft(find.text('حساب راکد قدیمی')).dy;

      expect(inactiveTop, greaterThan(activeTop));
      expect(inactiveTop, greaterThan(manualTop));
    });

    testWidgets('supports manual sorting in AccountsScreen and persists order across reload & SMS resync', (tester) async {
      tester.view.physicalSize = const Size(384, 856);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nowEpoch = DateTime.now().millisecondsSinceEpoch;
      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);
      final smsDao = _InMemorySmsDao(store);

      await accountDao.insertAccount(
        Account(
          name: 'حساب اول',
          initialBalance: 1000000,
          currentBalance: 1000000,
          colorHex: '#1E88E5',
          isManual: false,
          syncFromSms: true,
          bankKey: 'MELLAT',
          accountIdentifier: '1111',
          lastSmsSyncEpoch: nowEpoch - 10000,
        ),
      );
      await accountDao.insertAccount(
        Account(
          name: 'حساب دوم',
          initialBalance: 2000000,
          currentBalance: 2000000,
          colorHex: '#2E7D32',
          isManual: true,
        ),
      );
      await accountDao.insertAccount(
        Account(
          name: 'حساب سوم',
          initialBalance: 3000000,
          currentBalance: 3000000,
          colorHex: '#C62828',
          isManual: false,
          syncFromSms: true,
          bankKey: 'SINA',
          accountIdentifier: '3333',
          lastSmsSyncEpoch: nowEpoch - 10000,
        ),
      );

      final inbox = _FakeSmsInbox(
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: '9830007777',
            body: 'بانک ملت\nواریز به حساب 1111\nمانده: 90,000,000 ریال',
            receivedAtEpoch: nowEpoch,
          ),
        ],
      );

      final repo = AccountRepositoryImpl(
        AccountLocalDataSource(accountDao),
        smsInboxDataSource: inbox,
        smsSyncLocalDataSource: SmsSyncLocalDataSource(smsDao),
      );
      final syncService = SmsBalanceSyncService(
        syncUseCase: SyncBankBalancesFromSmsUseCase(
          SmsSyncRepositoryImpl(
            smsInboxDataSource: inbox,
            localDataSource: SmsSyncLocalDataSource(smsDao),
          ),
        ),
      );

      final controller = AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(repo),
        createAccountUseCase: CreateAccountUseCase(repo),
        updateAccountUseCase: UpdateAccountUseCase(repo),
        updateAccountsOrderUseCase: UpdateAccountsOrderUseCase(repo),
        deleteAccountUseCase: DeleteAccountUseCase(repo),
        smsBalanceSyncService: syncService,
      );
      Get.put(controller);

      await tester.pumpWidget(_wrapTestApp(const AccountsScreen()));
      await tester.pumpAndSettle();

      // Default order is id DESC: حساب سوم, حساب دوم, حساب اول
      expect(
        controller.accounts.map((a) => a.name).toList(),
        ['حساب سوم', 'حساب دوم', 'حساب اول'],
      );

      // Enter manual reorder mode
      await tester.tap(find.byIcon(Icons.swap_vert_rounded));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.reorderAccountsHint), findsOneWidget);

      // Move 'حساب اول' (index 2) up twice to index 0
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded).at(1));
      await tester.pumpAndSettle();

      // Finish reorder mode
      await tester.tap(find.byIcon(Icons.check_rounded));
      await tester.pumpAndSettle();

      expect(
        controller.accounts.map((a) => a.name).toList(),
        ['حساب اول', 'حساب سوم', 'حساب دوم'],
      );

      // Trigger non-destructive SMS update and reload from DB: manual order & names stay intact
      final updateFuture = controller.updateFromSms();
      await tester.pumpAndSettle();
      await updateFuture;
      await controller.loadAccounts();
      await tester.pumpAndSettle();

      expect(
        controller.accounts.map((a) => a.name).toList(),
        ['حساب اول', 'حساب سوم', 'حساب دوم'],
      );
      expect(controller.accounts.first.currentBalance, 9000000);
    });

    testWidgets('supports targeted registration by card/account number and finds only matching accounts in SMS', (tester) async {
      tester.view.physicalSize = const Size(384, 856);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nowEpoch = DateTime.now().millisecondsSinceEpoch;
      final store = _InMemoryAccountStore();
      final accountDao = _InMemoryAccountDao(store);
      final smsDao = _InMemorySmsDao(store);

      final inbox = _FakeSmsInbox(
        messages: [
          SmsMessageEntity(
            id: 1,
            sender: '9830007777',
            body: 'بانک ملت\nواریز به کارت 6104****5678\nمبلغ: 5,000,000 ریال\nمانده: 45,000,000 ریال',
            receivedAtEpoch: nowEpoch - 100000,
          ),
          SmsMessageEntity(
            id: 2,
            sender: 'Sina Bank',
            body: 'بانک سینا\nواریز به 226-12-4549453-1\nمبلغ: 2,000,000 ریال\nمانده: 22,000,000 ریال',
            receivedAtEpoch: nowEpoch - 50000,
          ),
          SmsMessageEntity(
            id: 3,
            sender: 'BLU',
            body: 'بلوبانک\nواریز 1,000,000 تومان\nموجودی: 12,000,000 تومان',
            receivedAtEpoch: nowEpoch - 10000,
          ),
        ],
      );

      final repo = AccountRepositoryImpl(
        AccountLocalDataSource(accountDao),
        smsInboxDataSource: inbox,
        smsSyncLocalDataSource: SmsSyncLocalDataSource(smsDao),
      );
      final syncService = SmsBalanceSyncService(
        syncUseCase: SyncBankBalancesFromSmsUseCase(
          SmsSyncRepositoryImpl(
            smsInboxDataSource: inbox,
            localDataSource: SmsSyncLocalDataSource(smsDao),
          ),
        ),
      );

      final controller = AccountsController(
        getAllAccountsUseCase: GetAllAccountsUseCase(repo),
        createAccountUseCase: CreateAccountUseCase(repo),
        updateAccountUseCase: UpdateAccountUseCase(repo),
        deleteAccountUseCase: DeleteAccountUseCase(repo),
        smsBalanceSyncService: syncService,
      );
      Get.put(controller);

      await tester.pumpWidget(_wrapTestApp(const AccountsScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap + -> معرفی کارت / حساب و یافتن از پیامک
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(AppStrings.addAccountTargeted), findsOneWidget);
      await tester.tap(find.text(AppStrings.addAccountTargeted));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(AppStrings.targetedAccountsSheetTitle), findsOneWidget);

      // Fill first account with card last4 (5678) and custom name
      await tester.enterText(find.byType(TextFormField).at(0), '5678');
      await tester.enterText(find.byType(TextFormField).at(2), 'کارت حقوقی ملت');

      // Add a 2nd draft account with full segmented Sina account number
      await tester.ensureVisible(find.text(AppStrings.addAnotherAccountDraft));
      await tester.tap(find.text(AppStrings.addAnotherAccountDraft));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(find.byType(TextFormField).at(4));
      await tester.enterText(
        find.byType(TextFormField).at(4),
        '226-12-4549453-1',
      );
      await tester.ensureVisible(find.byType(TextFormField).at(5));
      await tester.enterText(find.byType(TextFormField).at(5), 'حساب سینای من');

      // Submit targeted search
      await tester.ensureVisible(find.text(AppStrings.saveAndFindInSms));
      await tester.tap(find.text(AppStrings.saveAndFindInSms));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      // Only the 2 registered accounts exist with updated balances from SMS; BLU is NOT created!
      expect(controller.accounts.length, 2);
      expect(find.text('کارت حقوقی ملت'), findsOneWidget);
      expect(find.text('حساب سینای من'), findsOneWidget);
      expect(find.text('بلوبانک'), findsNothing);
      expect(
        controller.accounts
            .firstWhere((a) => a.name == 'کارت حقوقی ملت')
            .currentBalance,
        4500000,
      );
      expect(
        controller.accounts
            .firstWhere((a) => a.name == 'حساب سینای من')
            .currentBalance,
        2200000,
      );
    });
  });
}

class _FakeAppDatabase extends Fake implements AppDatabase {
  final AccountDao _accountDao;

  _FakeAppDatabase(this._accountDao);

  @override
  AccountDao get accountDao => _accountDao;
}
