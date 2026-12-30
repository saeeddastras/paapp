// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// **************************************************************************
// FloorGenerator
// **************************************************************************

abstract class $AppDatabaseBuilderContract {
  /// Adds migrations to the builder.
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations);

  /// Adds a database [Callback] to the builder.
  $AppDatabaseBuilderContract addCallback(Callback callback);

  /// Creates the database and initializes it.
  Future<AppDatabase> build();
}

// ignore: avoid_classes_with_only_static_members
class $FloorAppDatabase {
  /// Creates a database builder for a persistent database.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract databaseBuilder(String name) =>
      _$AppDatabaseBuilder(name);

  /// Creates a database builder for an in memory database.
  /// Information stored in an in memory database disappears when the process is killed.
  /// Once a database is built, you should keep a reference to it and re-use it.
  static $AppDatabaseBuilderContract inMemoryDatabaseBuilder() =>
      _$AppDatabaseBuilder(null);
}

class _$AppDatabaseBuilder implements $AppDatabaseBuilderContract {
  _$AppDatabaseBuilder(this.name);

  final String? name;

  final List<Migration> _migrations = [];

  Callback? _callback;

  @override
  $AppDatabaseBuilderContract addMigrations(List<Migration> migrations) {
    _migrations.addAll(migrations);
    return this;
  }

  @override
  $AppDatabaseBuilderContract addCallback(Callback callback) {
    _callback = callback;
    return this;
  }

  @override
  Future<AppDatabase> build() async {
    final path = name != null
        ? await sqfliteDatabaseFactory.getDatabasePath(name!)
        : ':memory:';
    final database = _$AppDatabase();
    database.database = await database.open(
      path,
      _migrations,
      _callback,
    );
    return database;
  }
}

class _$AppDatabase extends AppDatabase {
  _$AppDatabase([StreamController<String>? listener]) {
    changeListener = listener ?? StreamController<String>.broadcast();
  }

  AccountDao? _accountDaoInstance;

  PersonDao? _personDaoInstance;

  InstallmentDao? _installmentDaoInstance;

  RecurringBillDao? _recurringBillDaoInstance;

  ChequeDao? _chequeDaoInstance;

  SmsSyncDao? _smsSyncDaoInstance;

  Future<sqflite.Database> open(
    String path,
    List<Migration> migrations, [
    Callback? callback,
  ]) async {
    final databaseOptions = sqflite.OpenDatabaseOptions(
      version: 12,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
        await callback?.onConfigure?.call(database);
      },
      onOpen: (database) async {
        await callback?.onOpen?.call(database);
      },
      onUpgrade: (database, startVersion, endVersion) async {
        await MigrationAdapter.runMigrations(
            database, startVersion, endVersion, migrations);

        await callback?.onUpgrade?.call(database, startVersion, endVersion);
      },
      onCreate: (database, version) async {
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `accounts` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `name` TEXT NOT NULL, `card_number` TEXT, `initial_balance` INTEGER NOT NULL, `current_balance` INTEGER NOT NULL, `color_hex` TEXT NOT NULL, `include_in_total` INTEGER NOT NULL, `is_archived` INTEGER NOT NULL, `is_manual` INTEGER NOT NULL, `sync_from_sms` INTEGER NOT NULL, `sort_order` INTEGER NOT NULL, `bank_key` TEXT, `account_identifier` TEXT, `last_sms_sync_epoch` INTEGER)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `categories` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `name` TEXT NOT NULL, `type` TEXT NOT NULL, `icon_name` TEXT NOT NULL, `color_hex` TEXT NOT NULL, `monthly_budget` INTEGER)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `transactions` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `account_id` INTEGER NOT NULL, `to_account_id` INTEGER, `category_id` INTEGER, `type` TEXT NOT NULL, `amount` INTEGER NOT NULL, `date_epoch` INTEGER NOT NULL, `note` TEXT, `receipt_path` TEXT, FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE RESTRICT, FOREIGN KEY (`to_account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE RESTRICT, FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `persons` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `name` TEXT NOT NULL, `phone` TEXT, `card_number` TEXT, `iban` TEXT, `group_tag` TEXT NOT NULL, `include_in_net_worth` INTEGER NOT NULL, `created_at` INTEGER NOT NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `settlement_checkpoints` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `person_id` INTEGER NOT NULL, `settled_at` INTEGER NOT NULL, `note` TEXT, FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `person_entries` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `person_id` INTEGER NOT NULL, `type` TEXT NOT NULL, `amount` INTEGER NOT NULL, `title` TEXT NOT NULL, `note` TEXT, `entry_date` INTEGER NOT NULL, `due_date` INTEGER, `tracking_code` TEXT, `receipt_path` TEXT, `linked_account_tx_id` INTEGER, `settlement_id` INTEGER, `target_entry_id` INTEGER, FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE, FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`settlement_id`) REFERENCES `settlement_checkpoints` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`target_entry_id`) REFERENCES `person_entries` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `person_entry_items` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `entry_id` INTEGER NOT NULL, `item_title` TEXT NOT NULL, `item_amount` INTEGER NOT NULL, FOREIGN KEY (`entry_id`) REFERENCES `person_entries` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `installment_plans` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `category` TEXT NOT NULL, `sub_type` TEXT, `payment_method` TEXT NOT NULL, `title` TEXT NOT NULL, `provider_name` TEXT NOT NULL, `person_id` INTEGER, `principal_amount` INTEGER, `down_payment` INTEGER, `upfront_fee` INTEGER, `interest_rate` REAL, `disbursement_date` INTEGER, `default_account_id` INTEGER, `loan_tx_id` INTEGER, `total_amount` INTEGER NOT NULL, `total_count` INTEGER NOT NULL, `guarantee_type` TEXT NOT NULL, `guarantor_name` TEXT, `reference_code` TEXT, `interval_type` TEXT NOT NULL, `penalty_rate` REAL, `reminder_days_json` TEXT NOT NULL, `is_completed` INTEGER NOT NULL, `status` TEXT NOT NULL, `note` TEXT, `created_at` INTEGER NOT NULL, FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`default_account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`loan_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `plan_guarantees` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `plan_id` INTEGER NOT NULL, `guarantee_type` TEXT NOT NULL, `name` TEXT, `phone` TEXT, `amount` INTEGER, `sayadi_id` TEXT, `note` TEXT, FOREIGN KEY (`plan_id`) REFERENCES `installment_plans` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `plan_attachments` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `plan_id` INTEGER, `bill_id` INTEGER, `kind` TEXT NOT NULL, `title` TEXT, `file_path` TEXT NOT NULL, `created_at` INTEGER NOT NULL, FOREIGN KEY (`plan_id`) REFERENCES `installment_plans` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE, FOREIGN KEY (`bill_id`) REFERENCES `recurring_bills` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `installments` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `plan_id` INTEGER NOT NULL, `installment_number` INTEGER NOT NULL, `amount` INTEGER NOT NULL, `paid_amount` INTEGER NOT NULL, `waived_amount` INTEGER NOT NULL, `due_date` INTEGER NOT NULL, `cheque_sayadi_id` TEXT, `note` TEXT, FOREIGN KEY (`plan_id`) REFERENCES `installment_plans` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `installment_payments` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `installment_id` INTEGER NOT NULL, `amount` INTEGER NOT NULL, `paid_date` INTEGER NOT NULL, `is_early_settlement` INTEGER NOT NULL, `tracking_code` TEXT, `receipt_path` TEXT, `linked_account_tx_id` INTEGER, `note` TEXT, `created_at` INTEGER NOT NULL, FOREIGN KEY (`installment_id`) REFERENCES `installments` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE, FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `recurring_bills` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `title` TEXT NOT NULL, `bill_kind` TEXT NOT NULL, `bill_identifier` TEXT, `category_id` INTEGER, `default_amount` INTEGER NOT NULL, `is_variable_amount` INTEGER NOT NULL, `billing_cycle` TEXT NOT NULL, `due_day_of_month` INTEGER NOT NULL, `payment_method` TEXT NOT NULL, `active_months_mask` INTEGER NOT NULL, `person_id` INTEGER, `default_account_id` INTEGER, `reminder_days_json` TEXT NOT NULL, `renewal_reminder_days` INTEGER, `start_date` INTEGER NOT NULL, `end_date` INTEGER, `is_active` INTEGER NOT NULL, `note` TEXT, `created_at` INTEGER NOT NULL, FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`default_account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `bill_occurrences` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `bill_id` INTEGER NOT NULL, `period_key` TEXT NOT NULL, `due_date` INTEGER NOT NULL, `expected_amount` INTEGER NOT NULL, `paid_amount` INTEGER NOT NULL, `status` TEXT NOT NULL, `paid_date` INTEGER, `tracking_code` TEXT, `receipt_path` TEXT, `linked_account_tx_id` INTEGER, `note` TEXT, FOREIGN KEY (`bill_id`) REFERENCES `recurring_bills` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE, FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `cheques` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `type` TEXT NOT NULL, `sayadi_id` TEXT, `amount` INTEGER NOT NULL, `due_date` INTEGER NOT NULL, `bank_name` TEXT NOT NULL, `account_id` INTEGER, `person_id` INTEGER, `installment_id` INTEGER, `bill_occurrence_id` INTEGER, `status` TEXT NOT NULL, `is_sayad_registered` INTEGER NOT NULL, `linked_account_tx_id` INTEGER, `receipt_path` TEXT, `note` TEXT, FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`installment_id`) REFERENCES `installments` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`bill_occurrence_id`) REFERENCES `bill_occurrences` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL, FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `sms_bank_sources` (`id` INTEGER PRIMARY KEY AUTOINCREMENT, `sender_address` TEXT NOT NULL, `bank_key` TEXT NOT NULL, `bank_display_name` TEXT NOT NULL, `last_seen_epoch` INTEGER NOT NULL)');
        await database.execute(
            'CREATE TABLE IF NOT EXISTS `sms_sync_state` (`id` INTEGER NOT NULL, `last_scanned_sms_epoch` INTEGER NOT NULL, `last_sync_completed_at` INTEGER NOT NULL, PRIMARY KEY (`id`))');
        await database.execute(
            'CREATE INDEX `index_transactions_date_epoch` ON `transactions` (`date_epoch`)');
        await database.execute(
            'CREATE INDEX `index_settlement_checkpoints_person_id` ON `settlement_checkpoints` (`person_id`)');
        await database.execute(
            'CREATE INDEX `index_person_entries_person_id` ON `person_entries` (`person_id`)');
        await database.execute(
            'CREATE INDEX `index_person_entries_entry_date` ON `person_entries` (`entry_date`)');
        await database.execute(
            'CREATE INDEX `index_person_entries_target_entry_id` ON `person_entries` (`target_entry_id`)');
        await database.execute(
            'CREATE INDEX `index_person_entry_items_entry_id` ON `person_entry_items` (`entry_id`)');
        await database.execute(
            'CREATE INDEX `index_plan_guarantees_plan_id` ON `plan_guarantees` (`plan_id`)');
        await database.execute(
            'CREATE INDEX `index_plan_attachments_plan_id` ON `plan_attachments` (`plan_id`)');
        await database.execute(
            'CREATE INDEX `index_plan_attachments_bill_id` ON `plan_attachments` (`bill_id`)');
        await database.execute(
            'CREATE INDEX `index_installments_plan_id` ON `installments` (`plan_id`)');
        await database.execute(
            'CREATE INDEX `index_installments_due_date` ON `installments` (`due_date`)');
        await database.execute(
            'CREATE INDEX `index_installment_payments_installment_id` ON `installment_payments` (`installment_id`)');
        await database.execute(
            'CREATE INDEX `index_bill_occurrences_bill_id` ON `bill_occurrences` (`bill_id`)');
        await database.execute(
            'CREATE INDEX `index_bill_occurrences_due_date` ON `bill_occurrences` (`due_date`)');
        await database.execute(
            'CREATE UNIQUE INDEX `index_bill_occurrences_bill_id_period_key` ON `bill_occurrences` (`bill_id`, `period_key`)');
        await database.execute(
            'CREATE INDEX `index_cheques_due_date` ON `cheques` (`due_date`)');
        await database.execute(
            'CREATE INDEX `index_cheques_installment_id` ON `cheques` (`installment_id`)');
        await database.execute(
            'CREATE INDEX `index_cheques_bill_occurrence_id` ON `cheques` (`bill_occurrence_id`)');
        await database.execute(
            'CREATE INDEX `index_cheques_account_id` ON `cheques` (`account_id`)');
        await database.execute(
            'CREATE UNIQUE INDEX `index_sms_bank_sources_sender_address` ON `sms_bank_sources` (`sender_address`)');

        await callback?.onCreate?.call(database, version);
      },
    );
    return sqfliteDatabaseFactory.openDatabase(path, options: databaseOptions);
  }

  @override
  AccountDao get accountDao {
    return _accountDaoInstance ??= _$AccountDao(database, changeListener);
  }

  @override
  PersonDao get personDao {
    return _personDaoInstance ??= _$PersonDao(database, changeListener);
  }

  @override
  InstallmentDao get installmentDao {
    return _installmentDaoInstance ??=
        _$InstallmentDao(database, changeListener);
  }

  @override
  RecurringBillDao get recurringBillDao {
    return _recurringBillDaoInstance ??=
        _$RecurringBillDao(database, changeListener);
  }

  @override
  ChequeDao get chequeDao {
    return _chequeDaoInstance ??= _$ChequeDao(database, changeListener);
  }

  @override
  SmsSyncDao get smsSyncDao {
    return _smsSyncDaoInstance ??= _$SmsSyncDao(database, changeListener);
  }
}

class _$AccountDao extends AccountDao {
  _$AccountDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _accountInsertionAdapter = InsertionAdapter(
            database,
            'accounts',
            (Account item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'card_number': item.cardNumber,
                  'initial_balance': item.initialBalance,
                  'current_balance': item.currentBalance,
                  'color_hex': item.colorHex,
                  'include_in_total': item.includeInTotal ? 1 : 0,
                  'is_archived': item.isArchived ? 1 : 0,
                  'is_manual': item.isManual ? 1 : 0,
                  'sync_from_sms': item.syncFromSms ? 1 : 0,
                  'sort_order': item.sortOrder,
                  'bank_key': item.bankKey,
                  'account_identifier': item.accountIdentifier,
                  'last_sms_sync_epoch': item.lastSmsSyncEpoch
                }),
        _categoryInsertionAdapter = InsertionAdapter(
            database,
            'categories',
            (Category item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'type': item.type,
                  'icon_name': item.iconName,
                  'color_hex': item.colorHex,
                  'monthly_budget': item.monthlyBudget
                }),
        _accountTransactionInsertionAdapter = InsertionAdapter(
            database,
            'transactions',
            (AccountTransaction item) => <String, Object?>{
                  'id': item.id,
                  'account_id': item.accountId,
                  'to_account_id': item.toAccountId,
                  'category_id': item.categoryId,
                  'type': item.type,
                  'amount': item.amount,
                  'date_epoch': item.dateEpoch,
                  'note': item.note,
                  'receipt_path': item.receiptPath
                }),
        _accountUpdateAdapter = UpdateAdapter(
            database,
            'accounts',
            ['id'],
            (Account item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'card_number': item.cardNumber,
                  'initial_balance': item.initialBalance,
                  'current_balance': item.currentBalance,
                  'color_hex': item.colorHex,
                  'include_in_total': item.includeInTotal ? 1 : 0,
                  'is_archived': item.isArchived ? 1 : 0,
                  'is_manual': item.isManual ? 1 : 0,
                  'sync_from_sms': item.syncFromSms ? 1 : 0,
                  'sort_order': item.sortOrder,
                  'bank_key': item.bankKey,
                  'account_identifier': item.accountIdentifier,
                  'last_sms_sync_epoch': item.lastSmsSyncEpoch
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<Account> _accountInsertionAdapter;

  final InsertionAdapter<Category> _categoryInsertionAdapter;

  final InsertionAdapter<AccountTransaction>
      _accountTransactionInsertionAdapter;

  final UpdateAdapter<Account> _accountUpdateAdapter;

  @override
  Future<List<Account>> getAllAccounts() async {
    return _queryAdapter.queryList(
        'SELECT * FROM accounts ORDER BY is_archived ASC, id DESC',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?));
  }

  @override
  Future<List<Account>> getActiveAccounts() async {
    return _queryAdapter.queryList(
        'SELECT * FROM accounts WHERE is_archived = 0 ORDER BY id DESC',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?));
  }

  @override
  Future<Account?> getAccountById(int id) async {
    return _queryAdapter.query('SELECT * FROM accounts WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?),
        arguments: [id]);
  }

  @override
  Future<void> updateAccountSortOrder(
    int accountId,
    int sortOrder,
  ) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE accounts SET sort_order = ?2 WHERE id = ?1',
        arguments: [accountId, sortOrder]);
  }

  @override
  Future<void> deleteAccountById(int id) async {
    await _queryAdapter
        .queryNoReturn('DELETE FROM accounts WHERE id = ?1', arguments: [id]);
  }

  @override
  Future<int?> countTransactionsForAccount(int accountId) async {
    return _queryAdapter.query(
        'SELECT COUNT(*) FROM transactions WHERE account_id = ?1 OR to_account_id = ?1',
        mapper: (Map<String, Object?> row) => row.values.first as int,
        arguments: [accountId]);
  }

  @override
  Future<List<AccountTransaction>> getAccountTransactionsSince(
    int accountId,
    int sinceEpoch,
  ) async {
    return _queryAdapter.queryList(
        'SELECT * FROM transactions WHERE (account_id = ?1 OR to_account_id = ?1) AND date_epoch >= ?2 ORDER BY date_epoch DESC, id DESC',
        mapper: (Map<String, Object?> row) => AccountTransaction(id: row['id'] as int?, accountId: row['account_id'] as int, toAccountId: row['to_account_id'] as int?, categoryId: row['category_id'] as int?, type: row['type'] as String, amount: row['amount'] as int, dateEpoch: row['date_epoch'] as int, note: row['note'] as String?, receiptPath: row['receipt_path'] as String?),
        arguments: [accountId, sinceEpoch]);
  }

  @override
  Future<List<Category>> getAllCategories() async {
    return _queryAdapter.queryList(
        'SELECT * FROM categories ORDER BY type ASC, id ASC',
        mapper: (Map<String, Object?> row) => Category(
            id: row['id'] as int?,
            name: row['name'] as String,
            type: row['type'] as String,
            iconName: row['icon_name'] as String,
            colorHex: row['color_hex'] as String,
            monthlyBudget: row['monthly_budget'] as int?));
  }

  @override
  Future<List<AccountTransaction>> getAllTransactions() async {
    return _queryAdapter.queryList(
        'SELECT * FROM transactions ORDER BY date_epoch DESC, id DESC',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?));
  }

  @override
  Future<int> insertAccount(Account account) {
    return _accountInsertionAdapter.insertAndReturnId(
        account, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertCategory(Category category) {
    return _categoryInsertionAdapter.insertAndReturnId(
        category, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertTransaction(AccountTransaction transaction) {
    return _accountTransactionInsertionAdapter.insertAndReturnId(
        transaction, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateAccount(Account account) async {
    await _accountUpdateAdapter.update(account, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateAccountsSortOrder(List<int> orderedAccountIds) async {
    if (database is sqflite.Transaction) {
      await super.updateAccountsSortOrder(orderedAccountIds);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.accountDao
            .updateAccountsSortOrder(orderedAccountIds);
      });
    }
  }

  @override
  Future<bool> deleteAccountIfUnused(int accountId) async {
    if (database is sqflite.Transaction) {
      return super.deleteAccountIfUnused(accountId);
    } else {
      return (database as sqflite.Database)
          .transaction<bool>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.accountDao.deleteAccountIfUnused(accountId);
      });
    }
  }

  @override
  Future<int> deleteAccountsIfUnused(List<int> accountIds) async {
    if (database is sqflite.Transaction) {
      return super.deleteAccountsIfUnused(accountIds);
    } else {
      return (database as sqflite.Database)
          .transaction<int>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.accountDao
            .deleteAccountsIfUnused(accountIds);
      });
    }
  }
}

class _$PersonDao extends PersonDao {
  _$PersonDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _personInsertionAdapter = InsertionAdapter(
            database,
            'persons',
            (Person item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'phone': item.phone,
                  'card_number': item.cardNumber,
                  'iban': item.iban,
                  'group_tag': item.groupTag,
                  'include_in_net_worth': item.includeInNetWorth ? 1 : 0,
                  'created_at': item.createdAt
                }),
        _personEntryInsertionAdapter = InsertionAdapter(
            database,
            'person_entries',
            (PersonEntry item) => <String, Object?>{
                  'id': item.id,
                  'person_id': item.personId,
                  'type': item.type,
                  'amount': item.amount,
                  'title': item.title,
                  'note': item.note,
                  'entry_date': item.entryDate,
                  'due_date': item.dueDate,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'settlement_id': item.settlementId,
                  'target_entry_id': item.targetEntryId
                }),
        _personEntryItemInsertionAdapter = InsertionAdapter(
            database,
            'person_entry_items',
            (PersonEntryItem item) => <String, Object?>{
                  'id': item.id,
                  'entry_id': item.entryId,
                  'item_title': item.itemTitle,
                  'item_amount': item.itemAmount
                }),
        _settlementCheckpointInsertionAdapter = InsertionAdapter(
            database,
            'settlement_checkpoints',
            (SettlementCheckpoint item) => <String, Object?>{
                  'id': item.id,
                  'person_id': item.personId,
                  'settled_at': item.settledAt,
                  'note': item.note
                }),
        _accountTransactionInsertionAdapter = InsertionAdapter(
            database,
            'transactions',
            (AccountTransaction item) => <String, Object?>{
                  'id': item.id,
                  'account_id': item.accountId,
                  'to_account_id': item.toAccountId,
                  'category_id': item.categoryId,
                  'type': item.type,
                  'amount': item.amount,
                  'date_epoch': item.dateEpoch,
                  'note': item.note,
                  'receipt_path': item.receiptPath
                }),
        _personUpdateAdapter = UpdateAdapter(
            database,
            'persons',
            ['id'],
            (Person item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'phone': item.phone,
                  'card_number': item.cardNumber,
                  'iban': item.iban,
                  'group_tag': item.groupTag,
                  'include_in_net_worth': item.includeInNetWorth ? 1 : 0,
                  'created_at': item.createdAt
                }),
        _personEntryUpdateAdapter = UpdateAdapter(
            database,
            'person_entries',
            ['id'],
            (PersonEntry item) => <String, Object?>{
                  'id': item.id,
                  'person_id': item.personId,
                  'type': item.type,
                  'amount': item.amount,
                  'title': item.title,
                  'note': item.note,
                  'entry_date': item.entryDate,
                  'due_date': item.dueDate,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'settlement_id': item.settlementId,
                  'target_entry_id': item.targetEntryId
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<Person> _personInsertionAdapter;

  final InsertionAdapter<PersonEntry> _personEntryInsertionAdapter;

  final InsertionAdapter<PersonEntryItem> _personEntryItemInsertionAdapter;

  final InsertionAdapter<SettlementCheckpoint>
      _settlementCheckpointInsertionAdapter;

  final InsertionAdapter<AccountTransaction>
      _accountTransactionInsertionAdapter;

  final UpdateAdapter<Person> _personUpdateAdapter;

  final UpdateAdapter<PersonEntry> _personEntryUpdateAdapter;

  @override
  Future<List<Person>> getAllPersons() async {
    return _queryAdapter.queryList(
        'SELECT * FROM persons ORDER BY created_at DESC',
        mapper: (Map<String, Object?> row) => Person(
            id: row['id'] as int?,
            name: row['name'] as String,
            phone: row['phone'] as String?,
            cardNumber: row['card_number'] as String?,
            iban: row['iban'] as String?,
            groupTag: row['group_tag'] as String,
            includeInNetWorth: (row['include_in_net_worth'] as int) != 0,
            createdAt: row['created_at'] as int));
  }

  @override
  Future<Person?> getPersonById(int id) async {
    return _queryAdapter.query('SELECT * FROM persons WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Person(
            id: row['id'] as int?,
            name: row['name'] as String,
            phone: row['phone'] as String?,
            cardNumber: row['card_number'] as String?,
            iban: row['iban'] as String?,
            groupTag: row['group_tag'] as String,
            includeInNetWorth: (row['include_in_net_worth'] as int) != 0,
            createdAt: row['created_at'] as int),
        arguments: [id]);
  }

  @override
  Future<void> deletePersonById(int id) async {
    await _queryAdapter
        .queryNoReturn('DELETE FROM persons WHERE id = ?1', arguments: [id]);
  }

  @override
  Future<List<PersonEntry>> getEntriesByPerson(int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM person_entries WHERE person_id = ?1 ORDER BY entry_date DESC, id DESC',
        mapper: (Map<String, Object?> row) => PersonEntry(id: row['id'] as int?, personId: row['person_id'] as int, type: row['type'] as String, amount: row['amount'] as int, title: row['title'] as String, note: row['note'] as String?, entryDate: row['entry_date'] as int, dueDate: row['due_date'] as int?, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, settlementId: row['settlement_id'] as int?, targetEntryId: row['target_entry_id'] as int?),
        arguments: [personId]);
  }

  @override
  Future<List<PersonEntry>> getAllOpenEntries() async {
    return _queryAdapter.queryList(
        'SELECT * FROM person_entries WHERE settlement_id IS NULL',
        mapper: (Map<String, Object?> row) => PersonEntry(
            id: row['id'] as int?,
            personId: row['person_id'] as int,
            type: row['type'] as String,
            amount: row['amount'] as int,
            title: row['title'] as String,
            note: row['note'] as String?,
            entryDate: row['entry_date'] as int,
            dueDate: row['due_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            settlementId: row['settlement_id'] as int?,
            targetEntryId: row['target_entry_id'] as int?));
  }

  @override
  Future<List<PersonEntry>> getOpenEntriesWithDueDate() async {
    return _queryAdapter.queryList(
        'SELECT * FROM person_entries WHERE settlement_id IS NULL AND due_date IS NOT NULL ORDER BY due_date ASC, id ASC',
        mapper: (Map<String, Object?> row) => PersonEntry(
            id: row['id'] as int?,
            personId: row['person_id'] as int,
            type: row['type'] as String,
            amount: row['amount'] as int,
            title: row['title'] as String,
            note: row['note'] as String?,
            entryDate: row['entry_date'] as int,
            dueDate: row['due_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            settlementId: row['settlement_id'] as int?,
            targetEntryId: row['target_entry_id'] as int?));
  }

  @override
  Future<PersonEntry?> getEntryById(int id) async {
    return _queryAdapter.query('SELECT * FROM person_entries WHERE id = ?1',
        mapper: (Map<String, Object?> row) => PersonEntry(
            id: row['id'] as int?,
            personId: row['person_id'] as int,
            type: row['type'] as String,
            amount: row['amount'] as int,
            title: row['title'] as String,
            note: row['note'] as String?,
            entryDate: row['entry_date'] as int,
            dueDate: row['due_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            settlementId: row['settlement_id'] as int?,
            targetEntryId: row['target_entry_id'] as int?),
        arguments: [id]);
  }

  @override
  Future<void> deleteEntryById(int id) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM person_entries WHERE id = ?1',
        arguments: [id]);
  }

  @override
  Future<List<PersonEntryItem>> getItemsByEntry(int entryId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM person_entry_items WHERE entry_id = ?1 ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => PersonEntryItem(
            id: row['id'] as int?,
            entryId: row['entry_id'] as int,
            itemTitle: row['item_title'] as String,
            itemAmount: row['item_amount'] as int),
        arguments: [entryId]);
  }

  @override
  Future<List<PersonEntryItem>> getItemsByPerson(int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM person_entry_items WHERE entry_id IN (SELECT id FROM person_entries WHERE person_id = ?1) ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => PersonEntryItem(id: row['id'] as int?, entryId: row['entry_id'] as int, itemTitle: row['item_title'] as String, itemAmount: row['item_amount'] as int),
        arguments: [personId]);
  }

  @override
  Future<void> deleteItemsByEntry(int entryId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM person_entry_items WHERE entry_id = ?1',
        arguments: [entryId]);
  }

  @override
  Future<List<SettlementCheckpoint>> getCheckpointsByPerson(
      int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM settlement_checkpoints WHERE person_id = ?1 ORDER BY settled_at DESC, id DESC',
        mapper: (Map<String, Object?> row) => SettlementCheckpoint(id: row['id'] as int?, personId: row['person_id'] as int, settledAt: row['settled_at'] as int, note: row['note'] as String?),
        arguments: [personId]);
  }

  @override
  Future<void> assignOpenEntriesToCheckpoint(
    int personId,
    int checkpointId,
  ) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE person_entries SET settlement_id = ?2 WHERE person_id = ?1 AND settlement_id IS NULL',
        arguments: [personId, checkpointId]);
  }

  @override
  Future<void> clearEntriesCheckpoint(int checkpointId) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE person_entries SET settlement_id = NULL WHERE settlement_id = ?1',
        arguments: [checkpointId]);
  }

  @override
  Future<void> deleteCheckpointById(int checkpointId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM settlement_checkpoints WHERE id = ?1',
        arguments: [checkpointId]);
  }

  @override
  Future<List<InstallmentPlan>> getInstallmentPlansByPerson(
      int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_plans WHERE person_id = ?1 ORDER BY created_at DESC',
        mapper: (Map<String, Object?> row) => InstallmentPlan(id: row['id'] as int?, category: row['category'] as String, subType: row['sub_type'] as String?, paymentMethod: row['payment_method'] as String, title: row['title'] as String, providerName: row['provider_name'] as String, personId: row['person_id'] as int?, principalAmount: row['principal_amount'] as int?, downPayment: row['down_payment'] as int?, upfrontFee: row['upfront_fee'] as int?, interestRate: row['interest_rate'] as double?, disbursementDate: row['disbursement_date'] as int?, defaultAccountId: row['default_account_id'] as int?, loanTxId: row['loan_tx_id'] as int?, totalAmount: row['total_amount'] as int, totalCount: row['total_count'] as int, guaranteeType: row['guarantee_type'] as String, guarantorName: row['guarantor_name'] as String?, referenceCode: row['reference_code'] as String?, intervalType: row['interval_type'] as String, penaltyRate: row['penalty_rate'] as double?, reminderDaysJson: row['reminder_days_json'] as String, isCompleted: (row['is_completed'] as int) != 0, status: row['status'] as String, note: row['note'] as String?, createdAt: row['created_at'] as int),
        arguments: [personId]);
  }

  @override
  Future<List<Installment>> getInstallmentsForPersonPlans(int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installments WHERE plan_id IN (SELECT id FROM installment_plans WHERE person_id = ?1)',
        mapper: (Map<String, Object?> row) => Installment(id: row['id'] as int?, planId: row['plan_id'] as int, installmentNumber: row['installment_number'] as int, amount: row['amount'] as int, paidAmount: row['paid_amount'] as int, waivedAmount: row['waived_amount'] as int, dueDate: row['due_date'] as int, chequeSayadiId: row['cheque_sayadi_id'] as String?, note: row['note'] as String?),
        arguments: [personId]);
  }

  @override
  Future<List<RecurringBill>> getRecurringBillsByPerson(int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM recurring_bills WHERE person_id = ?1 ORDER BY created_at DESC',
        mapper: (Map<String, Object?> row) => RecurringBill(id: row['id'] as int?, title: row['title'] as String, billKind: row['bill_kind'] as String, billIdentifier: row['bill_identifier'] as String?, categoryId: row['category_id'] as int?, defaultAmount: row['default_amount'] as int, isVariableAmount: (row['is_variable_amount'] as int) != 0, billingCycle: row['billing_cycle'] as String, dueDayOfMonth: row['due_day_of_month'] as int, paymentMethod: row['payment_method'] as String, activeMonthsMask: row['active_months_mask'] as int, personId: row['person_id'] as int?, defaultAccountId: row['default_account_id'] as int?, reminderDaysJson: row['reminder_days_json'] as String, renewalReminderDays: row['renewal_reminder_days'] as int?, startDate: row['start_date'] as int, endDate: row['end_date'] as int?, isActive: (row['is_active'] as int) != 0, note: row['note'] as String?, createdAt: row['created_at'] as int),
        arguments: [personId]);
  }

  @override
  Future<List<BillOccurrence>> getBillOccurrencesForPersonBills(
      int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE bill_id IN (SELECT id FROM recurring_bills WHERE person_id = ?1)',
        mapper: (Map<String, Object?> row) => BillOccurrence(id: row['id'] as int?, billId: row['bill_id'] as int, periodKey: row['period_key'] as String, dueDate: row['due_date'] as int, expectedAmount: row['expected_amount'] as int, paidAmount: row['paid_amount'] as int, status: row['status'] as String, paidDate: row['paid_date'] as int?, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, note: row['note'] as String?),
        arguments: [personId]);
  }

  @override
  Future<List<Cheque>> getChequesByPerson(int personId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE person_id = ?1 ORDER BY due_date ASC, id DESC',
        mapper: (Map<String, Object?> row) => Cheque(id: row['id'] as int?, type: row['type'] as String, sayadiId: row['sayadi_id'] as String?, amount: row['amount'] as int, dueDate: row['due_date'] as int, bankName: row['bank_name'] as String, accountId: row['account_id'] as int?, personId: row['person_id'] as int?, installmentId: row['installment_id'] as int?, billOccurrenceId: row['bill_occurrence_id'] as int?, status: row['status'] as String, isSayadRegistered: (row['is_sayad_registered'] as int) != 0, linkedAccountTxId: row['linked_account_tx_id'] as int?, receiptPath: row['receipt_path'] as String?, note: row['note'] as String?),
        arguments: [personId]);
  }

  @override
  Future<Account?> getAccountById(int accountId) async {
    return _queryAdapter.query('SELECT * FROM accounts WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?),
        arguments: [accountId]);
  }

  @override
  Future<void> updateAccountBalance(
    int accountId,
    int newBalance,
  ) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE accounts SET current_balance = ?2 WHERE id = ?1',
        arguments: [accountId, newBalance]);
  }

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async {
    return _queryAdapter.query('SELECT * FROM transactions WHERE id = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [txId]);
  }

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    await _queryAdapter.queryNoReturn('DELETE FROM transactions WHERE id = ?1',
        arguments: [txId]);
  }

  @override
  Future<List<PersonEntry>> getPersonEntriesByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM person_entries WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => PersonEntry(
            id: row['id'] as int?,
            personId: row['person_id'] as int,
            type: row['type'] as String,
            amount: row['amount'] as int,
            title: row['title'] as String,
            note: row['note'] as String?,
            entryDate: row['entry_date'] as int,
            dueDate: row['due_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            settlementId: row['settlement_id'] as int?,
            targetEntryId: row['target_entry_id'] as int?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_payments WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(
            id: row['id'] as int?,
            installmentId: row['installment_id'] as int,
            amount: row['amount'] as int,
            paidDate: row['paid_date'] as int,
            isEarlySettlement: (row['is_early_settlement'] as int) != 0,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [receiptPath]);
  }

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM transactions WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_attachments WHERE file_path = ?1',
        mapper: (Map<String, Object?> row) => PlanAttachment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int?,
            billId: row['bill_id'] as int?,
            kind: row['kind'] as String,
            title: row['title'] as String?,
            filePath: row['file_path'] as String,
            createdAt: row['created_at'] as int),
        arguments: [filePath]);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<int> insertPerson(Person person) {
    return _personInsertionAdapter.insertAndReturnId(
        person, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertEntry(PersonEntry entry) {
    return _personEntryInsertionAdapter.insertAndReturnId(
        entry, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertEntryItems(List<PersonEntryItem> items) async {
    await _personEntryItemInsertionAdapter.insertList(
        items, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertCheckpoint(SettlementCheckpoint checkpoint) {
    return _settlementCheckpointInsertionAdapter.insertAndReturnId(
        checkpoint, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) {
    return _accountTransactionInsertionAdapter.insertAndReturnId(
        transaction, OnConflictStrategy.abort);
  }

  @override
  Future<void> updatePerson(Person person) async {
    await _personUpdateAdapter.update(person, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateEntry(PersonEntry entry) async {
    await _personEntryUpdateAdapter.update(entry, OnConflictStrategy.abort);
  }

  @override
  Future<int> createEntryAtomic(
    PersonEntry entry,
    List<PersonEntryItem> items,
    int? accountId,
    String? txType,
    String? txNote,
  ) async {
    if (database is sqflite.Transaction) {
      return super.createEntryAtomic(entry, items, accountId, txType, txNote);
    } else {
      return (database as sqflite.Database)
          .transaction<int>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.personDao
            .createEntryAtomic(entry, items, accountId, txType, txNote);
      });
    }
  }

  @override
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
    if (database is sqflite.Transaction) {
      return super.updateEntryAtomic(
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
          items);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.personDao.updateEntryAtomic(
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
            items);
      });
    }
  }

  @override
  Future<String> deleteEntryAtomic(int entryId) async {
    if (database is sqflite.Transaction) {
      return super.deleteEntryAtomic(entryId);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.personDao.deleteEntryAtomic(entryId);
      });
    }
  }

  @override
  Future<int> closeSettlementPeriodAtomic(
    int personId,
    int settledAt,
    String? note,
  ) async {
    if (database is sqflite.Transaction) {
      return super.closeSettlementPeriodAtomic(personId, settledAt, note);
    } else {
      return (database as sqflite.Database)
          .transaction<int>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.personDao
            .closeSettlementPeriodAtomic(personId, settledAt, note);
      });
    }
  }

  @override
  Future<void> reopenSettlementPeriodAtomic(
    int personId,
    int checkpointId,
  ) async {
    if (database is sqflite.Transaction) {
      await super.reopenSettlementPeriodAtomic(personId, checkpointId);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.personDao
            .reopenSettlementPeriodAtomic(personId, checkpointId);
      });
    }
  }

  @override
  Future<List<String>> deletePersonAtomic(int personId) async {
    if (database is sqflite.Transaction) {
      return super.deletePersonAtomic(personId);
    } else {
      return (database as sqflite.Database)
          .transaction<List<String>>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.personDao.deletePersonAtomic(personId);
      });
    }
  }
}

class _$InstallmentDao extends InstallmentDao {
  _$InstallmentDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _installmentPlanInsertionAdapter = InsertionAdapter(
            database,
            'installment_plans',
            (InstallmentPlan item) => <String, Object?>{
                  'id': item.id,
                  'category': item.category,
                  'sub_type': item.subType,
                  'payment_method': item.paymentMethod,
                  'title': item.title,
                  'provider_name': item.providerName,
                  'person_id': item.personId,
                  'principal_amount': item.principalAmount,
                  'down_payment': item.downPayment,
                  'upfront_fee': item.upfrontFee,
                  'interest_rate': item.interestRate,
                  'disbursement_date': item.disbursementDate,
                  'default_account_id': item.defaultAccountId,
                  'loan_tx_id': item.loanTxId,
                  'total_amount': item.totalAmount,
                  'total_count': item.totalCount,
                  'guarantee_type': item.guaranteeType,
                  'guarantor_name': item.guarantorName,
                  'reference_code': item.referenceCode,
                  'interval_type': item.intervalType,
                  'penalty_rate': item.penaltyRate,
                  'reminder_days_json': item.reminderDaysJson,
                  'is_completed': item.isCompleted ? 1 : 0,
                  'status': item.status,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _planGuaranteeInsertionAdapter = InsertionAdapter(
            database,
            'plan_guarantees',
            (PlanGuarantee item) => <String, Object?>{
                  'id': item.id,
                  'plan_id': item.planId,
                  'guarantee_type': item.guaranteeType,
                  'name': item.name,
                  'phone': item.phone,
                  'amount': item.amount,
                  'sayadi_id': item.sayadiId,
                  'note': item.note
                }),
        _planAttachmentInsertionAdapter = InsertionAdapter(
            database,
            'plan_attachments',
            (PlanAttachment item) => <String, Object?>{
                  'id': item.id,
                  'plan_id': item.planId,
                  'bill_id': item.billId,
                  'kind': item.kind,
                  'title': item.title,
                  'file_path': item.filePath,
                  'created_at': item.createdAt
                }),
        _chequeInsertionAdapter = InsertionAdapter(
            database,
            'cheques',
            (Cheque item) => <String, Object?>{
                  'id': item.id,
                  'type': item.type,
                  'sayadi_id': item.sayadiId,
                  'amount': item.amount,
                  'due_date': item.dueDate,
                  'bank_name': item.bankName,
                  'account_id': item.accountId,
                  'person_id': item.personId,
                  'installment_id': item.installmentId,
                  'bill_occurrence_id': item.billOccurrenceId,
                  'status': item.status,
                  'is_sayad_registered': item.isSayadRegistered ? 1 : 0,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'receipt_path': item.receiptPath,
                  'note': item.note
                }),
        _installmentInsertionAdapter = InsertionAdapter(
            database,
            'installments',
            (Installment item) => <String, Object?>{
                  'id': item.id,
                  'plan_id': item.planId,
                  'installment_number': item.installmentNumber,
                  'amount': item.amount,
                  'paid_amount': item.paidAmount,
                  'waived_amount': item.waivedAmount,
                  'due_date': item.dueDate,
                  'cheque_sayadi_id': item.chequeSayadiId,
                  'note': item.note
                }),
        _installmentPaymentInsertionAdapter = InsertionAdapter(
            database,
            'installment_payments',
            (InstallmentPayment item) => <String, Object?>{
                  'id': item.id,
                  'installment_id': item.installmentId,
                  'amount': item.amount,
                  'paid_date': item.paidDate,
                  'is_early_settlement': item.isEarlySettlement ? 1 : 0,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _accountTransactionInsertionAdapter = InsertionAdapter(
            database,
            'transactions',
            (AccountTransaction item) => <String, Object?>{
                  'id': item.id,
                  'account_id': item.accountId,
                  'to_account_id': item.toAccountId,
                  'category_id': item.categoryId,
                  'type': item.type,
                  'amount': item.amount,
                  'date_epoch': item.dateEpoch,
                  'note': item.note,
                  'receipt_path': item.receiptPath
                }),
        _installmentPlanUpdateAdapter = UpdateAdapter(
            database,
            'installment_plans',
            ['id'],
            (InstallmentPlan item) => <String, Object?>{
                  'id': item.id,
                  'category': item.category,
                  'sub_type': item.subType,
                  'payment_method': item.paymentMethod,
                  'title': item.title,
                  'provider_name': item.providerName,
                  'person_id': item.personId,
                  'principal_amount': item.principalAmount,
                  'down_payment': item.downPayment,
                  'upfront_fee': item.upfrontFee,
                  'interest_rate': item.interestRate,
                  'disbursement_date': item.disbursementDate,
                  'default_account_id': item.defaultAccountId,
                  'loan_tx_id': item.loanTxId,
                  'total_amount': item.totalAmount,
                  'total_count': item.totalCount,
                  'guarantee_type': item.guaranteeType,
                  'guarantor_name': item.guarantorName,
                  'reference_code': item.referenceCode,
                  'interval_type': item.intervalType,
                  'penalty_rate': item.penaltyRate,
                  'reminder_days_json': item.reminderDaysJson,
                  'is_completed': item.isCompleted ? 1 : 0,
                  'status': item.status,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _chequeUpdateAdapter = UpdateAdapter(
            database,
            'cheques',
            ['id'],
            (Cheque item) => <String, Object?>{
                  'id': item.id,
                  'type': item.type,
                  'sayadi_id': item.sayadiId,
                  'amount': item.amount,
                  'due_date': item.dueDate,
                  'bank_name': item.bankName,
                  'account_id': item.accountId,
                  'person_id': item.personId,
                  'installment_id': item.installmentId,
                  'bill_occurrence_id': item.billOccurrenceId,
                  'status': item.status,
                  'is_sayad_registered': item.isSayadRegistered ? 1 : 0,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'receipt_path': item.receiptPath,
                  'note': item.note
                }),
        _installmentUpdateAdapter = UpdateAdapter(
            database,
            'installments',
            ['id'],
            (Installment item) => <String, Object?>{
                  'id': item.id,
                  'plan_id': item.planId,
                  'installment_number': item.installmentNumber,
                  'amount': item.amount,
                  'paid_amount': item.paidAmount,
                  'waived_amount': item.waivedAmount,
                  'due_date': item.dueDate,
                  'cheque_sayadi_id': item.chequeSayadiId,
                  'note': item.note
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<InstallmentPlan> _installmentPlanInsertionAdapter;

  final InsertionAdapter<PlanGuarantee> _planGuaranteeInsertionAdapter;

  final InsertionAdapter<PlanAttachment> _planAttachmentInsertionAdapter;

  final InsertionAdapter<Cheque> _chequeInsertionAdapter;

  final InsertionAdapter<Installment> _installmentInsertionAdapter;

  final InsertionAdapter<InstallmentPayment>
      _installmentPaymentInsertionAdapter;

  final InsertionAdapter<AccountTransaction>
      _accountTransactionInsertionAdapter;

  final UpdateAdapter<InstallmentPlan> _installmentPlanUpdateAdapter;

  final UpdateAdapter<Cheque> _chequeUpdateAdapter;

  final UpdateAdapter<Installment> _installmentUpdateAdapter;

  @override
  Future<List<InstallmentPlan>> getAllPlans() async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_plans ORDER BY CASE WHEN status = \'CANCELLED\' THEN 2 WHEN is_completed = 1 THEN 1 ELSE 0 END ASC, created_at DESC',
        mapper: (Map<String, Object?> row) => InstallmentPlan(
            id: row['id'] as int?,
            category: row['category'] as String,
            subType: row['sub_type'] as String?,
            paymentMethod: row['payment_method'] as String,
            title: row['title'] as String,
            providerName: row['provider_name'] as String,
            personId: row['person_id'] as int?,
            principalAmount: row['principal_amount'] as int?,
            downPayment: row['down_payment'] as int?,
            upfrontFee: row['upfront_fee'] as int?,
            interestRate: row['interest_rate'] as double?,
            disbursementDate: row['disbursement_date'] as int?,
            defaultAccountId: row['default_account_id'] as int?,
            loanTxId: row['loan_tx_id'] as int?,
            totalAmount: row['total_amount'] as int,
            totalCount: row['total_count'] as int,
            guaranteeType: row['guarantee_type'] as String,
            guarantorName: row['guarantor_name'] as String?,
            referenceCode: row['reference_code'] as String?,
            intervalType: row['interval_type'] as String,
            penaltyRate: row['penalty_rate'] as double?,
            reminderDaysJson: row['reminder_days_json'] as String,
            isCompleted: (row['is_completed'] as int) != 0,
            status: row['status'] as String,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int));
  }

  @override
  Future<InstallmentPlan?> getPlanById(int planId) async {
    return _queryAdapter.query('SELECT * FROM installment_plans WHERE id = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPlan(
            id: row['id'] as int?,
            category: row['category'] as String,
            subType: row['sub_type'] as String?,
            paymentMethod: row['payment_method'] as String,
            title: row['title'] as String,
            providerName: row['provider_name'] as String,
            personId: row['person_id'] as int?,
            principalAmount: row['principal_amount'] as int?,
            downPayment: row['down_payment'] as int?,
            upfrontFee: row['upfront_fee'] as int?,
            interestRate: row['interest_rate'] as double?,
            disbursementDate: row['disbursement_date'] as int?,
            defaultAccountId: row['default_account_id'] as int?,
            loanTxId: row['loan_tx_id'] as int?,
            totalAmount: row['total_amount'] as int,
            totalCount: row['total_count'] as int,
            guaranteeType: row['guarantee_type'] as String,
            guarantorName: row['guarantor_name'] as String?,
            referenceCode: row['reference_code'] as String?,
            intervalType: row['interval_type'] as String,
            penaltyRate: row['penalty_rate'] as double?,
            reminderDaysJson: row['reminder_days_json'] as String,
            isCompleted: (row['is_completed'] as int) != 0,
            status: row['status'] as String,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [planId]);
  }

  @override
  Future<void> deletePlanById(int planId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM installment_plans WHERE id = ?1',
        arguments: [planId]);
  }

  @override
  Future<List<PlanGuarantee>> getAllGuarantees() async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_guarantees ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => PlanGuarantee(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            guaranteeType: row['guarantee_type'] as String,
            name: row['name'] as String?,
            phone: row['phone'] as String?,
            amount: row['amount'] as int?,
            sayadiId: row['sayadi_id'] as String?,
            note: row['note'] as String?));
  }

  @override
  Future<List<PlanGuarantee>> getGuaranteesByPlan(int planId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_guarantees WHERE plan_id = ?1 ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => PlanGuarantee(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            guaranteeType: row['guarantee_type'] as String,
            name: row['name'] as String?,
            phone: row['phone'] as String?,
            amount: row['amount'] as int?,
            sayadiId: row['sayadi_id'] as String?,
            note: row['note'] as String?),
        arguments: [planId]);
  }

  @override
  Future<void> deleteGuaranteesByPlan(int planId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM plan_guarantees WHERE plan_id = ?1',
        arguments: [planId]);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByPlan(int planId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_attachments WHERE plan_id = ?1 ORDER BY created_at DESC, id DESC',
        mapper: (Map<String, Object?> row) => PlanAttachment(id: row['id'] as int?, planId: row['plan_id'] as int?, billId: row['bill_id'] as int?, kind: row['kind'] as String, title: row['title'] as String?, filePath: row['file_path'] as String, createdAt: row['created_at'] as int),
        arguments: [planId]);
  }

  @override
  Future<PlanAttachment?> getAttachmentById(int id) async {
    return _queryAdapter.query('SELECT * FROM plan_attachments WHERE id = ?1',
        mapper: (Map<String, Object?> row) => PlanAttachment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int?,
            billId: row['bill_id'] as int?,
            kind: row['kind'] as String,
            title: row['title'] as String?,
            filePath: row['file_path'] as String,
            createdAt: row['created_at'] as int),
        arguments: [id]);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_attachments WHERE file_path = ?1',
        mapper: (Map<String, Object?> row) => PlanAttachment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int?,
            billId: row['bill_id'] as int?,
            kind: row['kind'] as String,
            title: row['title'] as String?,
            filePath: row['file_path'] as String,
            createdAt: row['created_at'] as int),
        arguments: [filePath]);
  }

  @override
  Future<void> deleteAttachmentById(int id) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM plan_attachments WHERE id = ?1',
        arguments: [id]);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<Cheque>> getChequesByInstallment(int installmentId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE installment_id = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [installmentId]);
  }

  @override
  Future<List<BillOccurrence>> getBillOccurrencesByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<Installment>> getAllInstallments() async {
    return _queryAdapter.queryList(
        'SELECT * FROM installments ORDER BY due_date ASC',
        mapper: (Map<String, Object?> row) => Installment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            installmentNumber: row['installment_number'] as int,
            amount: row['amount'] as int,
            paidAmount: row['paid_amount'] as int,
            waivedAmount: row['waived_amount'] as int,
            dueDate: row['due_date'] as int,
            chequeSayadiId: row['cheque_sayadi_id'] as String?,
            note: row['note'] as String?));
  }

  @override
  Future<List<Installment>> getInstallmentsByPlan(int planId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installments WHERE plan_id = ?1 ORDER BY installment_number ASC',
        mapper: (Map<String, Object?> row) => Installment(id: row['id'] as int?, planId: row['plan_id'] as int, installmentNumber: row['installment_number'] as int, amount: row['amount'] as int, paidAmount: row['paid_amount'] as int, waivedAmount: row['waived_amount'] as int, dueDate: row['due_date'] as int, chequeSayadiId: row['cheque_sayadi_id'] as String?, note: row['note'] as String?),
        arguments: [planId]);
  }

  @override
  Future<Installment?> getInstallmentById(int id) async {
    return _queryAdapter.query('SELECT * FROM installments WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Installment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            installmentNumber: row['installment_number'] as int,
            amount: row['amount'] as int,
            paidAmount: row['paid_amount'] as int,
            waivedAmount: row['waived_amount'] as int,
            dueDate: row['due_date'] as int,
            chequeSayadiId: row['cheque_sayadi_id'] as String?,
            note: row['note'] as String?),
        arguments: [id]);
  }

  @override
  Future<List<Installment>> getUnpaidInstallments() async {
    return _queryAdapter.queryList(
        'SELECT * FROM installments WHERE (paid_amount + waived_amount) < amount ORDER BY due_date ASC',
        mapper: (Map<String, Object?> row) => Installment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            installmentNumber: row['installment_number'] as int,
            amount: row['amount'] as int,
            paidAmount: row['paid_amount'] as int,
            waivedAmount: row['waived_amount'] as int,
            dueDate: row['due_date'] as int,
            chequeSayadiId: row['cheque_sayadi_id'] as String?,
            note: row['note'] as String?));
  }

  @override
  Future<List<Installment>> getOverdueInstallments(int nowEpoch) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installments WHERE (paid_amount + waived_amount) < amount AND due_date < ?1 ORDER BY due_date ASC',
        mapper: (Map<String, Object?> row) => Installment(id: row['id'] as int?, planId: row['plan_id'] as int, installmentNumber: row['installment_number'] as int, amount: row['amount'] as int, paidAmount: row['paid_amount'] as int, waivedAmount: row['waived_amount'] as int, dueDate: row['due_date'] as int, chequeSayadiId: row['cheque_sayadi_id'] as String?, note: row['note'] as String?),
        arguments: [nowEpoch]);
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByInstallment(
      int installmentId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_payments WHERE installment_id = ?1 ORDER BY paid_date DESC, id DESC',
        mapper: (Map<String, Object?> row) => InstallmentPayment(id: row['id'] as int?, installmentId: row['installment_id'] as int, amount: row['amount'] as int, paidDate: row['paid_date'] as int, isEarlySettlement: (row['is_early_settlement'] as int) != 0, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, note: row['note'] as String?, createdAt: row['created_at'] as int),
        arguments: [installmentId]);
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByPlan(int planId) async {
    return _queryAdapter.queryList(
        'SELECT p.* FROM installment_payments p INNER JOIN installments i ON p.installment_id = i.id WHERE i.plan_id = ?1 ORDER BY p.paid_date DESC, p.id DESC',
        mapper: (Map<String, Object?> row) => InstallmentPayment(id: row['id'] as int?, installmentId: row['installment_id'] as int, amount: row['amount'] as int, paidDate: row['paid_date'] as int, isEarlySettlement: (row['is_early_settlement'] as int) != 0, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, note: row['note'] as String?, createdAt: row['created_at'] as int),
        arguments: [planId]);
  }

  @override
  Future<InstallmentPayment?> getPaymentById(int paymentId) async {
    return _queryAdapter.query(
        'SELECT * FROM installment_payments WHERE id = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(
            id: row['id'] as int?,
            installmentId: row['installment_id'] as int,
            amount: row['amount'] as int,
            paidDate: row['paid_date'] as int,
            isEarlySettlement: (row['is_early_settlement'] as int) != 0,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [paymentId]);
  }

  @override
  Future<List<InstallmentPayment>> getEarlySettlementPaymentsByPlan(
      int planId) async {
    return _queryAdapter.queryList(
        'SELECT p.* FROM installment_payments p INNER JOIN installments i ON p.installment_id = i.id WHERE i.plan_id = ?1 AND p.is_early_settlement = 1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(id: row['id'] as int?, installmentId: row['installment_id'] as int, amount: row['amount'] as int, paidDate: row['paid_date'] as int, isEarlySettlement: (row['is_early_settlement'] as int) != 0, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, note: row['note'] as String?, createdAt: row['created_at'] as int),
        arguments: [planId]);
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_payments WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(
            id: row['id'] as int?,
            installmentId: row['installment_id'] as int,
            amount: row['amount'] as int,
            paidDate: row['paid_date'] as int,
            isEarlySettlement: (row['is_early_settlement'] as int) != 0,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [receiptPath]);
  }

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM transactions WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<void> deletePaymentById(int paymentId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM installment_payments WHERE id = ?1',
        arguments: [paymentId]);
  }

  @override
  Future<void> deleteEarlySettlementPaymentsByPlan(int planId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM installment_payments WHERE is_early_settlement = 1 AND installment_id IN (SELECT id FROM installments WHERE plan_id = ?1)',
        arguments: [planId]);
  }

  @override
  Future<Account?> getAccountById(int accountId) async {
    return _queryAdapter.query('SELECT * FROM accounts WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?),
        arguments: [accountId]);
  }

  @override
  Future<void> updateAccountBalance(
    int accountId,
    int newBalance,
  ) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE accounts SET current_balance = ?2 WHERE id = ?1',
        arguments: [accountId, newBalance]);
  }

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async {
    return _queryAdapter.query('SELECT * FROM transactions WHERE id = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [txId]);
  }

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    await _queryAdapter.queryNoReturn('DELETE FROM transactions WHERE id = ?1',
        arguments: [txId]);
  }

  @override
  Future<int> insertPlan(InstallmentPlan plan) {
    return _installmentPlanInsertionAdapter.insertAndReturnId(
        plan, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertGuarantees(List<PlanGuarantee> guarantees) async {
    await _planGuaranteeInsertionAdapter.insertList(
        guarantees, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAttachment(PlanAttachment attachment) {
    return _planAttachmentInsertionAdapter.insertAndReturnId(
        attachment, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertCheque(Cheque cheque) {
    return _chequeInsertionAdapter.insertAndReturnId(
        cheque, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertInstallment(Installment installment) {
    return _installmentInsertionAdapter.insertAndReturnId(
        installment, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertInstallments(List<Installment> installments) async {
    await _installmentInsertionAdapter.insertList(
        installments, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertPayment(InstallmentPayment payment) {
    return _installmentPaymentInsertionAdapter.insertAndReturnId(
        payment, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) {
    return _accountTransactionInsertionAdapter.insertAndReturnId(
        transaction, OnConflictStrategy.abort);
  }

  @override
  Future<void> updatePlan(InstallmentPlan plan) async {
    await _installmentPlanUpdateAdapter.update(plan, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateCheque(Cheque cheque) async {
    await _chequeUpdateAdapter.update(cheque, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateInstallment(Installment installment) async {
    await _installmentUpdateAdapter.update(
        installment, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateInstallments(List<Installment> installments) async {
    await _installmentUpdateAdapter.updateList(
        installments, OnConflictStrategy.abort);
  }

  @override
  Future<int> createPlanWithInstallments(
    InstallmentPlan plan,
    List<Installment> Function(int) buildRows,
    int createdAt,
    String initialPaymentNote,
    List<PlanGuarantee> Function(int)? buildGuarantees,
    int? depositLoanToAccountId,
    String? loanTxNote,
    bool autoCreateCheques,
    bool isSayadRegistered,
    int? chequeAccountId,
  ) async {
    if (database is sqflite.Transaction) {
      return super.createPlanWithInstallments(
          plan,
          buildRows,
          createdAt,
          initialPaymentNote,
          buildGuarantees,
          depositLoanToAccountId,
          loanTxNote,
          autoCreateCheques,
          isSayadRegistered,
          chequeAccountId);
    } else {
      return (database as sqflite.Database)
          .transaction<int>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.installmentDao.createPlanWithInstallments(
            plan,
            buildRows,
            createdAt,
            initialPaymentNote,
            buildGuarantees,
            depositLoanToAccountId,
            loanTxNote,
            autoCreateCheques,
            isSayadRegistered,
            chequeAccountId);
      });
    }
  }

  @override
  Future<void> updatePlanMetadataAtomic(
    InstallmentPlan updatedPlan,
    List<PlanGuarantee> guarantees,
    Map<int, int> updatedDueDatesByInstallmentId,
  ) async {
    if (database is sqflite.Transaction) {
      await super.updatePlanMetadataAtomic(
          updatedPlan, guarantees, updatedDueDatesByInstallmentId);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao.updatePlanMetadataAtomic(
            updatedPlan, guarantees, updatedDueDatesByInstallmentId);
      });
    }
  }

  @override
  Future<void> batchUpdateSayadiIdsAtomic(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  ) async {
    if (database is sqflite.Transaction) {
      await super.batchUpdateSayadiIdsAtomic(planId, sayadiByInstallmentId);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao
            .batchUpdateSayadiIdsAtomic(planId, sayadiByInstallmentId);
      });
    }
  }

  @override
  Future<void> setPlanCancelledAtomic(
    int planId,
    bool cancelled,
  ) async {
    if (database is sqflite.Transaction) {
      await super.setPlanCancelledAtomic(planId, cancelled);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao
            .setPlanCancelledAtomic(planId, cancelled);
      });
    }
  }

  @override
  Future<void> updatePlanAndRefreshCompletion(InstallmentPlan plan) async {
    if (database is sqflite.Transaction) {
      await super.updatePlanAndRefreshCompletion(plan);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao
            .updatePlanAndRefreshCompletion(plan);
      });
    }
  }

  @override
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
    if (database is sqflite.Transaction) {
      return super.payInstallmentAtomic(installmentId, amount, paidDate,
          accountId, txNote, trackingCode, receiptPath, note, createdAt);
    } else {
      return (database as sqflite.Database)
          .transaction<int>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.installmentDao.payInstallmentAtomic(
            installmentId,
            amount,
            paidDate,
            accountId,
            txNote,
            trackingCode,
            receiptPath,
            note,
            createdAt);
      });
    }
  }

  @override
  Future<String> rollbackPaymentAtomic(int paymentId) async {
    if (database is sqflite.Transaction) {
      return super.rollbackPaymentAtomic(paymentId);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.installmentDao
            .rollbackPaymentAtomic(paymentId);
      });
    }
  }

  @override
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
    if (database is sqflite.Transaction) {
      await super.earlySettlePlanAtomic(planId, discountAmount, paidDate,
          accountId, txNote, trackingCode, note, createdAt);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao.earlySettlePlanAtomic(
            planId,
            discountAmount,
            paidDate,
            accountId,
            txNote,
            trackingCode,
            note,
            createdAt);
      });
    }
  }

  @override
  Future<void> undoEarlySettlementAtomic(int planId) async {
    if (database is sqflite.Transaction) {
      await super.undoEarlySettlementAtomic(planId);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao
            .undoEarlySettlementAtomic(planId);
      });
    }
  }

  @override
  Future<void> updateInstallmentAmountAtomic(
    int installmentId,
    int newAmount,
    bool applyToFollowingUnpaid,
    String? chequeSayadiId,
    String? note,
  ) async {
    if (database is sqflite.Transaction) {
      await super.updateInstallmentAmountAtomic(installmentId, newAmount,
          applyToFollowingUnpaid, chequeSayadiId, note);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.installmentDao.updateInstallmentAmountAtomic(
            installmentId,
            newAmount,
            applyToFollowingUnpaid,
            chequeSayadiId,
            note);
      });
    }
  }

  @override
  Future<List<String>> deletePlanAndCollectReceiptsAtomic(int planId) async {
    if (database is sqflite.Transaction) {
      return super.deletePlanAndCollectReceiptsAtomic(planId);
    } else {
      return (database as sqflite.Database)
          .transaction<List<String>>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.installmentDao
            .deletePlanAndCollectReceiptsAtomic(planId);
      });
    }
  }

  @override
  Future<String> deleteAttachmentAndCollectOrphanAtomic(
      int attachmentId) async {
    if (database is sqflite.Transaction) {
      return super.deleteAttachmentAndCollectOrphanAtomic(attachmentId);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.installmentDao
            .deleteAttachmentAndCollectOrphanAtomic(attachmentId);
      });
    }
  }
}

class _$RecurringBillDao extends RecurringBillDao {
  _$RecurringBillDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _recurringBillInsertionAdapter = InsertionAdapter(
            database,
            'recurring_bills',
            (RecurringBill item) => <String, Object?>{
                  'id': item.id,
                  'title': item.title,
                  'bill_kind': item.billKind,
                  'bill_identifier': item.billIdentifier,
                  'category_id': item.categoryId,
                  'default_amount': item.defaultAmount,
                  'is_variable_amount': item.isVariableAmount ? 1 : 0,
                  'billing_cycle': item.billingCycle,
                  'due_day_of_month': item.dueDayOfMonth,
                  'payment_method': item.paymentMethod,
                  'active_months_mask': item.activeMonthsMask,
                  'person_id': item.personId,
                  'default_account_id': item.defaultAccountId,
                  'reminder_days_json': item.reminderDaysJson,
                  'renewal_reminder_days': item.renewalReminderDays,
                  'start_date': item.startDate,
                  'end_date': item.endDate,
                  'is_active': item.isActive ? 1 : 0,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _billOccurrenceInsertionAdapter = InsertionAdapter(
            database,
            'bill_occurrences',
            (BillOccurrence item) => <String, Object?>{
                  'id': item.id,
                  'bill_id': item.billId,
                  'period_key': item.periodKey,
                  'due_date': item.dueDate,
                  'expected_amount': item.expectedAmount,
                  'paid_amount': item.paidAmount,
                  'status': item.status,
                  'paid_date': item.paidDate,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'note': item.note
                }),
        _categoryInsertionAdapter = InsertionAdapter(
            database,
            'categories',
            (Category item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'type': item.type,
                  'icon_name': item.iconName,
                  'color_hex': item.colorHex,
                  'monthly_budget': item.monthlyBudget
                }),
        _accountTransactionInsertionAdapter = InsertionAdapter(
            database,
            'transactions',
            (AccountTransaction item) => <String, Object?>{
                  'id': item.id,
                  'account_id': item.accountId,
                  'to_account_id': item.toAccountId,
                  'category_id': item.categoryId,
                  'type': item.type,
                  'amount': item.amount,
                  'date_epoch': item.dateEpoch,
                  'note': item.note,
                  'receipt_path': item.receiptPath
                }),
        _planAttachmentInsertionAdapter = InsertionAdapter(
            database,
            'plan_attachments',
            (PlanAttachment item) => <String, Object?>{
                  'id': item.id,
                  'plan_id': item.planId,
                  'bill_id': item.billId,
                  'kind': item.kind,
                  'title': item.title,
                  'file_path': item.filePath,
                  'created_at': item.createdAt
                }),
        _recurringBillUpdateAdapter = UpdateAdapter(
            database,
            'recurring_bills',
            ['id'],
            (RecurringBill item) => <String, Object?>{
                  'id': item.id,
                  'title': item.title,
                  'bill_kind': item.billKind,
                  'bill_identifier': item.billIdentifier,
                  'category_id': item.categoryId,
                  'default_amount': item.defaultAmount,
                  'is_variable_amount': item.isVariableAmount ? 1 : 0,
                  'billing_cycle': item.billingCycle,
                  'due_day_of_month': item.dueDayOfMonth,
                  'payment_method': item.paymentMethod,
                  'active_months_mask': item.activeMonthsMask,
                  'person_id': item.personId,
                  'default_account_id': item.defaultAccountId,
                  'reminder_days_json': item.reminderDaysJson,
                  'renewal_reminder_days': item.renewalReminderDays,
                  'start_date': item.startDate,
                  'end_date': item.endDate,
                  'is_active': item.isActive ? 1 : 0,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _billOccurrenceUpdateAdapter = UpdateAdapter(
            database,
            'bill_occurrences',
            ['id'],
            (BillOccurrence item) => <String, Object?>{
                  'id': item.id,
                  'bill_id': item.billId,
                  'period_key': item.periodKey,
                  'due_date': item.dueDate,
                  'expected_amount': item.expectedAmount,
                  'paid_amount': item.paidAmount,
                  'status': item.status,
                  'paid_date': item.paidDate,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'note': item.note
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<RecurringBill> _recurringBillInsertionAdapter;

  final InsertionAdapter<BillOccurrence> _billOccurrenceInsertionAdapter;

  final InsertionAdapter<Category> _categoryInsertionAdapter;

  final InsertionAdapter<AccountTransaction>
      _accountTransactionInsertionAdapter;

  final InsertionAdapter<PlanAttachment> _planAttachmentInsertionAdapter;

  final UpdateAdapter<RecurringBill> _recurringBillUpdateAdapter;

  final UpdateAdapter<BillOccurrence> _billOccurrenceUpdateAdapter;

  @override
  Future<List<RecurringBill>> getAllBills() async {
    return _queryAdapter.queryList(
        'SELECT * FROM recurring_bills ORDER BY is_active DESC, created_at DESC',
        mapper: (Map<String, Object?> row) => RecurringBill(
            id: row['id'] as int?,
            title: row['title'] as String,
            billKind: row['bill_kind'] as String,
            billIdentifier: row['bill_identifier'] as String?,
            categoryId: row['category_id'] as int?,
            defaultAmount: row['default_amount'] as int,
            isVariableAmount: (row['is_variable_amount'] as int) != 0,
            billingCycle: row['billing_cycle'] as String,
            dueDayOfMonth: row['due_day_of_month'] as int,
            paymentMethod: row['payment_method'] as String,
            activeMonthsMask: row['active_months_mask'] as int,
            personId: row['person_id'] as int?,
            defaultAccountId: row['default_account_id'] as int?,
            reminderDaysJson: row['reminder_days_json'] as String,
            renewalReminderDays: row['renewal_reminder_days'] as int?,
            startDate: row['start_date'] as int,
            endDate: row['end_date'] as int?,
            isActive: (row['is_active'] as int) != 0,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int));
  }

  @override
  Future<List<RecurringBill>> getActiveBills() async {
    return _queryAdapter.queryList(
        'SELECT * FROM recurring_bills WHERE is_active = 1 ORDER BY id DESC',
        mapper: (Map<String, Object?> row) => RecurringBill(
            id: row['id'] as int?,
            title: row['title'] as String,
            billKind: row['bill_kind'] as String,
            billIdentifier: row['bill_identifier'] as String?,
            categoryId: row['category_id'] as int?,
            defaultAmount: row['default_amount'] as int,
            isVariableAmount: (row['is_variable_amount'] as int) != 0,
            billingCycle: row['billing_cycle'] as String,
            dueDayOfMonth: row['due_day_of_month'] as int,
            paymentMethod: row['payment_method'] as String,
            activeMonthsMask: row['active_months_mask'] as int,
            personId: row['person_id'] as int?,
            defaultAccountId: row['default_account_id'] as int?,
            reminderDaysJson: row['reminder_days_json'] as String,
            renewalReminderDays: row['renewal_reminder_days'] as int?,
            startDate: row['start_date'] as int,
            endDate: row['end_date'] as int?,
            isActive: (row['is_active'] as int) != 0,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int));
  }

  @override
  Future<RecurringBill?> getBillById(int billId) async {
    return _queryAdapter.query('SELECT * FROM recurring_bills WHERE id = ?1',
        mapper: (Map<String, Object?> row) => RecurringBill(
            id: row['id'] as int?,
            title: row['title'] as String,
            billKind: row['bill_kind'] as String,
            billIdentifier: row['bill_identifier'] as String?,
            categoryId: row['category_id'] as int?,
            defaultAmount: row['default_amount'] as int,
            isVariableAmount: (row['is_variable_amount'] as int) != 0,
            billingCycle: row['billing_cycle'] as String,
            dueDayOfMonth: row['due_day_of_month'] as int,
            paymentMethod: row['payment_method'] as String,
            activeMonthsMask: row['active_months_mask'] as int,
            personId: row['person_id'] as int?,
            defaultAccountId: row['default_account_id'] as int?,
            reminderDaysJson: row['reminder_days_json'] as String,
            renewalReminderDays: row['renewal_reminder_days'] as int?,
            startDate: row['start_date'] as int,
            endDate: row['end_date'] as int?,
            isActive: (row['is_active'] as int) != 0,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [billId]);
  }

  @override
  Future<void> deleteBillById(int billId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM recurring_bills WHERE id = ?1',
        arguments: [billId]);
  }

  @override
  Future<List<BillOccurrence>> getAllOccurrences() async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences ORDER BY due_date DESC, id DESC',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?));
  }

  @override
  Future<List<BillOccurrence>> getOccurrencesByBill(int billId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE bill_id = ?1 ORDER BY due_date DESC, id DESC',
        mapper: (Map<String, Object?> row) => BillOccurrence(id: row['id'] as int?, billId: row['bill_id'] as int, periodKey: row['period_key'] as String, dueDate: row['due_date'] as int, expectedAmount: row['expected_amount'] as int, paidAmount: row['paid_amount'] as int, status: row['status'] as String, paidDate: row['paid_date'] as int?, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, note: row['note'] as String?),
        arguments: [billId]);
  }

  @override
  Future<BillOccurrence?> getOccurrenceById(int id) async {
    return _queryAdapter.query('SELECT * FROM bill_occurrences WHERE id = ?1',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?),
        arguments: [id]);
  }

  @override
  Future<List<BillOccurrence>> getPendingOccurrencesUpTo(
      int maxDueEpoch) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE status = \'PENDING\' AND due_date <= ?1 ORDER BY due_date ASC',
        mapper: (Map<String, Object?> row) => BillOccurrence(id: row['id'] as int?, billId: row['bill_id'] as int, periodKey: row['period_key'] as String, dueDate: row['due_date'] as int, expectedAmount: row['expected_amount'] as int, paidAmount: row['paid_amount'] as int, status: row['status'] as String, paidDate: row['paid_date'] as int?, trackingCode: row['tracking_code'] as String?, receiptPath: row['receipt_path'] as String?, linkedAccountTxId: row['linked_account_tx_id'] as int?, note: row['note'] as String?),
        arguments: [maxDueEpoch]);
  }

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<Category>> getExpenseCategories() async {
    return _queryAdapter.queryList(
        'SELECT * FROM categories WHERE type = \'EXPENSE\' ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => Category(
            id: row['id'] as int?,
            name: row['name'] as String,
            type: row['type'] as String,
            iconName: row['icon_name'] as String,
            colorHex: row['color_hex'] as String,
            monthlyBudget: row['monthly_budget'] as int?));
  }

  @override
  Future<Account?> getAccountById(int accountId) async {
    return _queryAdapter.query('SELECT * FROM accounts WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?),
        arguments: [accountId]);
  }

  @override
  Future<void> updateAccountBalance(
    int accountId,
    int newBalance,
  ) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE accounts SET current_balance = ?2 WHERE id = ?1',
        arguments: [accountId, newBalance]);
  }

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async {
    return _queryAdapter.query('SELECT * FROM transactions WHERE id = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [txId]);
  }

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    await _queryAdapter.queryNoReturn('DELETE FROM transactions WHERE id = ?1',
        arguments: [txId]);
  }

  @override
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_payments WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(
            id: row['id'] as int?,
            installmentId: row['installment_id'] as int,
            amount: row['amount'] as int,
            paidDate: row['paid_date'] as int,
            isEarlySettlement: (row['is_early_settlement'] as int) != 0,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [receiptPath]);
  }

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM transactions WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByBill(int billId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_attachments WHERE bill_id = ?1 ORDER BY created_at DESC, id DESC',
        mapper: (Map<String, Object?> row) => PlanAttachment(id: row['id'] as int?, planId: row['plan_id'] as int?, billId: row['bill_id'] as int?, kind: row['kind'] as String, title: row['title'] as String?, filePath: row['file_path'] as String, createdAt: row['created_at'] as int),
        arguments: [billId]);
  }

  @override
  Future<PlanAttachment?> getAttachmentById(int id) async {
    return _queryAdapter.query('SELECT * FROM plan_attachments WHERE id = ?1',
        mapper: (Map<String, Object?> row) => PlanAttachment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int?,
            billId: row['bill_id'] as int?,
            kind: row['kind'] as String,
            title: row['title'] as String?,
            filePath: row['file_path'] as String,
            createdAt: row['created_at'] as int),
        arguments: [id]);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_attachments WHERE file_path = ?1',
        mapper: (Map<String, Object?> row) => PlanAttachment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int?,
            billId: row['bill_id'] as int?,
            kind: row['kind'] as String,
            title: row['title'] as String?,
            filePath: row['file_path'] as String,
            createdAt: row['created_at'] as int),
        arguments: [filePath]);
  }

  @override
  Future<void> deleteAttachmentById(int id) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM plan_attachments WHERE id = ?1',
        arguments: [id]);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<int> insertBill(RecurringBill bill) {
    return _recurringBillInsertionAdapter.insertAndReturnId(
        bill, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertOccurrenceIgnore(BillOccurrence occurrence) {
    return _billOccurrenceInsertionAdapter.insertAndReturnId(
        occurrence, OnConflictStrategy.ignore);
  }

  @override
  Future<void> insertOccurrencesIgnore(List<BillOccurrence> occurrences) async {
    await _billOccurrenceInsertionAdapter.insertList(
        occurrences, OnConflictStrategy.ignore);
  }

  @override
  Future<int> insertCategory(Category category) {
    return _categoryInsertionAdapter.insertAndReturnId(
        category, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) {
    return _accountTransactionInsertionAdapter.insertAndReturnId(
        transaction, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAttachment(PlanAttachment attachment) {
    return _planAttachmentInsertionAdapter.insertAndReturnId(
        attachment, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateBill(RecurringBill bill) async {
    await _recurringBillUpdateAdapter.update(bill, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateOccurrence(BillOccurrence occurrence) async {
    await _billOccurrenceUpdateAdapter.update(
        occurrence, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateOccurrences(List<BillOccurrence> occurrences) async {
    await _billOccurrenceUpdateAdapter.updateList(
        occurrences, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateBillAndPendingOccurrencesAtomic(
      RecurringBill updatedBill) async {
    if (database is sqflite.Transaction) {
      await super.updateBillAndPendingOccurrencesAtomic(updatedBill);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.recurringBillDao
            .updateBillAndPendingOccurrencesAtomic(updatedBill);
      });
    }
  }

  @override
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
    if (database is sqflite.Transaction) {
      await super.payOccurrenceAtomic(occurrenceId, paidAmount, paidDate,
          accountId, txNote, categoryId, trackingCode, receiptPath, note);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.recurringBillDao.payOccurrenceAtomic(
            occurrenceId,
            paidAmount,
            paidDate,
            accountId,
            txNote,
            categoryId,
            trackingCode,
            receiptPath,
            note);
      });
    }
  }

  @override
  Future<String> rollbackOccurrencePaymentAtomic(int occurrenceId) async {
    if (database is sqflite.Transaction) {
      return super.rollbackOccurrencePaymentAtomic(occurrenceId);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.recurringBillDao
            .rollbackOccurrencePaymentAtomic(occurrenceId);
      });
    }
  }

  @override
  Future<void> skipOccurrenceAtomic(
    int occurrenceId,
    String? note,
  ) async {
    if (database is sqflite.Transaction) {
      await super.skipOccurrenceAtomic(occurrenceId, note);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.recurringBillDao
            .skipOccurrenceAtomic(occurrenceId, note);
      });
    }
  }

  @override
  Future<void> unskipOccurrenceAtomic(int occurrenceId) async {
    if (database is sqflite.Transaction) {
      await super.unskipOccurrenceAtomic(occurrenceId);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.recurringBillDao
            .unskipOccurrenceAtomic(occurrenceId);
      });
    }
  }

  @override
  Future<void> updateOccurrenceAmountAtomic(
    int occurrenceId,
    int newExpectedAmount,
    String? note,
  ) async {
    if (database is sqflite.Transaction) {
      await super
          .updateOccurrenceAmountAtomic(occurrenceId, newExpectedAmount, note);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.recurringBillDao.updateOccurrenceAmountAtomic(
            occurrenceId, newExpectedAmount, note);
      });
    }
  }

  @override
  Future<int> renewBillAtomic(
    int oldBillId,
    RecurringBill newBill,
  ) async {
    if (database is sqflite.Transaction) {
      return super.renewBillAtomic(oldBillId, newBill);
    } else {
      return (database as sqflite.Database)
          .transaction<int>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.recurringBillDao
            .renewBillAtomic(oldBillId, newBill);
      });
    }
  }

  @override
  Future<List<String>> deleteBillAndCollectReceiptsAtomic(int billId) async {
    if (database is sqflite.Transaction) {
      return super.deleteBillAndCollectReceiptsAtomic(billId);
    } else {
      return (database as sqflite.Database)
          .transaction<List<String>>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.recurringBillDao
            .deleteBillAndCollectReceiptsAtomic(billId);
      });
    }
  }

  @override
  Future<String> deleteAttachmentAndCollectOrphanAtomic(
      int attachmentId) async {
    if (database is sqflite.Transaction) {
      return super.deleteAttachmentAndCollectOrphanAtomic(attachmentId);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.recurringBillDao
            .deleteAttachmentAndCollectOrphanAtomic(attachmentId);
      });
    }
  }
}

class _$ChequeDao extends ChequeDao {
  _$ChequeDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _chequeInsertionAdapter = InsertionAdapter(
            database,
            'cheques',
            (Cheque item) => <String, Object?>{
                  'id': item.id,
                  'type': item.type,
                  'sayadi_id': item.sayadiId,
                  'amount': item.amount,
                  'due_date': item.dueDate,
                  'bank_name': item.bankName,
                  'account_id': item.accountId,
                  'person_id': item.personId,
                  'installment_id': item.installmentId,
                  'bill_occurrence_id': item.billOccurrenceId,
                  'status': item.status,
                  'is_sayad_registered': item.isSayadRegistered ? 1 : 0,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'receipt_path': item.receiptPath,
                  'note': item.note
                }),
        _accountTransactionInsertionAdapter = InsertionAdapter(
            database,
            'transactions',
            (AccountTransaction item) => <String, Object?>{
                  'id': item.id,
                  'account_id': item.accountId,
                  'to_account_id': item.toAccountId,
                  'category_id': item.categoryId,
                  'type': item.type,
                  'amount': item.amount,
                  'date_epoch': item.dateEpoch,
                  'note': item.note,
                  'receipt_path': item.receiptPath
                }),
        _installmentPaymentInsertionAdapter = InsertionAdapter(
            database,
            'installment_payments',
            (InstallmentPayment item) => <String, Object?>{
                  'id': item.id,
                  'installment_id': item.installmentId,
                  'amount': item.amount,
                  'paid_date': item.paidDate,
                  'is_early_settlement': item.isEarlySettlement ? 1 : 0,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _chequeUpdateAdapter = UpdateAdapter(
            database,
            'cheques',
            ['id'],
            (Cheque item) => <String, Object?>{
                  'id': item.id,
                  'type': item.type,
                  'sayadi_id': item.sayadiId,
                  'amount': item.amount,
                  'due_date': item.dueDate,
                  'bank_name': item.bankName,
                  'account_id': item.accountId,
                  'person_id': item.personId,
                  'installment_id': item.installmentId,
                  'bill_occurrence_id': item.billOccurrenceId,
                  'status': item.status,
                  'is_sayad_registered': item.isSayadRegistered ? 1 : 0,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'receipt_path': item.receiptPath,
                  'note': item.note
                }),
        _installmentUpdateAdapter = UpdateAdapter(
            database,
            'installments',
            ['id'],
            (Installment item) => <String, Object?>{
                  'id': item.id,
                  'plan_id': item.planId,
                  'installment_number': item.installmentNumber,
                  'amount': item.amount,
                  'paid_amount': item.paidAmount,
                  'waived_amount': item.waivedAmount,
                  'due_date': item.dueDate,
                  'cheque_sayadi_id': item.chequeSayadiId,
                  'note': item.note
                }),
        _installmentPlanUpdateAdapter = UpdateAdapter(
            database,
            'installment_plans',
            ['id'],
            (InstallmentPlan item) => <String, Object?>{
                  'id': item.id,
                  'category': item.category,
                  'sub_type': item.subType,
                  'payment_method': item.paymentMethod,
                  'title': item.title,
                  'provider_name': item.providerName,
                  'person_id': item.personId,
                  'principal_amount': item.principalAmount,
                  'down_payment': item.downPayment,
                  'upfront_fee': item.upfrontFee,
                  'interest_rate': item.interestRate,
                  'disbursement_date': item.disbursementDate,
                  'default_account_id': item.defaultAccountId,
                  'loan_tx_id': item.loanTxId,
                  'total_amount': item.totalAmount,
                  'total_count': item.totalCount,
                  'guarantee_type': item.guaranteeType,
                  'guarantor_name': item.guarantorName,
                  'reference_code': item.referenceCode,
                  'interval_type': item.intervalType,
                  'penalty_rate': item.penaltyRate,
                  'reminder_days_json': item.reminderDaysJson,
                  'is_completed': item.isCompleted ? 1 : 0,
                  'status': item.status,
                  'note': item.note,
                  'created_at': item.createdAt
                }),
        _billOccurrenceUpdateAdapter = UpdateAdapter(
            database,
            'bill_occurrences',
            ['id'],
            (BillOccurrence item) => <String, Object?>{
                  'id': item.id,
                  'bill_id': item.billId,
                  'period_key': item.periodKey,
                  'due_date': item.dueDate,
                  'expected_amount': item.expectedAmount,
                  'paid_amount': item.paidAmount,
                  'status': item.status,
                  'paid_date': item.paidDate,
                  'tracking_code': item.trackingCode,
                  'receipt_path': item.receiptPath,
                  'linked_account_tx_id': item.linkedAccountTxId,
                  'note': item.note
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<Cheque> _chequeInsertionAdapter;

  final InsertionAdapter<AccountTransaction>
      _accountTransactionInsertionAdapter;

  final InsertionAdapter<InstallmentPayment>
      _installmentPaymentInsertionAdapter;

  final UpdateAdapter<Cheque> _chequeUpdateAdapter;

  final UpdateAdapter<Installment> _installmentUpdateAdapter;

  final UpdateAdapter<InstallmentPlan> _installmentPlanUpdateAdapter;

  final UpdateAdapter<BillOccurrence> _billOccurrenceUpdateAdapter;

  @override
  Future<List<Cheque>> getAllCheques() async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques ORDER BY CASE WHEN status = \'BOUNCED\' THEN 0 WHEN status = \'PENDING\' THEN 1 WHEN status = \'RETURNED\' THEN 2 ELSE 3 END ASC, due_date ASC, id DESC',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?));
  }

  @override
  Future<Cheque?> getChequeById(int id) async {
    return _queryAdapter.query('SELECT * FROM cheques WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [id]);
  }

  @override
  Future<List<Cheque>> getPendingNonInstallmentIssuedChequesUpTo(
      int maxDueEpoch) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE type = \'ISSUED\' AND status IN (\'PENDING\', \'BOUNCED\') AND installment_id IS NULL AND bill_occurrence_id IS NULL AND due_date <= ?1 ORDER BY due_date ASC',
        mapper: (Map<String, Object?> row) => Cheque(id: row['id'] as int?, type: row['type'] as String, sayadiId: row['sayadi_id'] as String?, amount: row['amount'] as int, dueDate: row['due_date'] as int, bankName: row['bank_name'] as String, accountId: row['account_id'] as int?, personId: row['person_id'] as int?, installmentId: row['installment_id'] as int?, billOccurrenceId: row['bill_occurrence_id'] as int?, status: row['status'] as String, isSayadRegistered: (row['is_sayad_registered'] as int) != 0, linkedAccountTxId: row['linked_account_tx_id'] as int?, receiptPath: row['receipt_path'] as String?, note: row['note'] as String?),
        arguments: [maxDueEpoch]);
  }

  @override
  Future<List<Cheque>> getPendingIssuedCheques() async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE type = \'ISSUED\' AND status = \'PENDING\' ORDER BY due_date ASC',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?));
  }

  @override
  Future<List<Cheque>> getChequesByInstallment(int installmentId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE installment_id = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [installmentId]);
  }

  @override
  Future<List<Cheque>> getChequesByBillOccurrence(int billOccurrenceId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE bill_occurrence_id = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [billOccurrenceId]);
  }

  @override
  Future<List<Cheque>> getChequesByReceiptPath(String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM cheques WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => Cheque(
            id: row['id'] as int?,
            type: row['type'] as String,
            sayadiId: row['sayadi_id'] as String?,
            amount: row['amount'] as int,
            dueDate: row['due_date'] as int,
            bankName: row['bank_name'] as String,
            accountId: row['account_id'] as int?,
            personId: row['person_id'] as int?,
            installmentId: row['installment_id'] as int?,
            billOccurrenceId: row['bill_occurrence_id'] as int?,
            status: row['status'] as String,
            isSayadRegistered: (row['is_sayad_registered'] as int) != 0,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            receiptPath: row['receipt_path'] as String?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<void> deleteChequeById(int id) async {
    await _queryAdapter
        .queryNoReturn('DELETE FROM cheques WHERE id = ?1', arguments: [id]);
  }

  @override
  Future<Account?> getAccountById(int accountId) async {
    return _queryAdapter.query('SELECT * FROM accounts WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?),
        arguments: [accountId]);
  }

  @override
  Future<void> updateAccountBalance(
    int accountId,
    int newBalance,
  ) async {
    await _queryAdapter.queryNoReturn(
        'UPDATE accounts SET current_balance = ?2 WHERE id = ?1',
        arguments: [accountId, newBalance]);
  }

  @override
  Future<AccountTransaction?> getAccountTransactionById(int txId) async {
    return _queryAdapter.query('SELECT * FROM transactions WHERE id = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [txId]);
  }

  @override
  Future<void> deleteAccountTransactionById(int txId) async {
    await _queryAdapter.queryNoReturn('DELETE FROM transactions WHERE id = ?1',
        arguments: [txId]);
  }

  @override
  Future<Installment?> getInstallmentById(int id) async {
    return _queryAdapter.query('SELECT * FROM installments WHERE id = ?1',
        mapper: (Map<String, Object?> row) => Installment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            installmentNumber: row['installment_number'] as int,
            amount: row['amount'] as int,
            paidAmount: row['paid_amount'] as int,
            waivedAmount: row['waived_amount'] as int,
            dueDate: row['due_date'] as int,
            chequeSayadiId: row['cheque_sayadi_id'] as String?,
            note: row['note'] as String?),
        arguments: [id]);
  }

  @override
  Future<List<Installment>> getInstallmentsByPlan(int planId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installments WHERE plan_id = ?1',
        mapper: (Map<String, Object?> row) => Installment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int,
            installmentNumber: row['installment_number'] as int,
            amount: row['amount'] as int,
            paidAmount: row['paid_amount'] as int,
            waivedAmount: row['waived_amount'] as int,
            dueDate: row['due_date'] as int,
            chequeSayadiId: row['cheque_sayadi_id'] as String?,
            note: row['note'] as String?),
        arguments: [planId]);
  }

  @override
  Future<List<InstallmentPayment>> getPaymentsByInstallment(
      int installmentId) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_payments WHERE installment_id = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(
            id: row['id'] as int?,
            installmentId: row['installment_id'] as int,
            amount: row['amount'] as int,
            paidDate: row['paid_date'] as int,
            isEarlySettlement: (row['is_early_settlement'] as int) != 0,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [installmentId]);
  }

  @override
  Future<void> deletePaymentsByLinkedTxId(int linkedTxId) async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM installment_payments WHERE linked_account_tx_id = ?1',
        arguments: [linkedTxId]);
  }

  @override
  Future<InstallmentPlan?> getPlanById(int planId) async {
    return _queryAdapter.query('SELECT * FROM installment_plans WHERE id = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPlan(
            id: row['id'] as int?,
            category: row['category'] as String,
            subType: row['sub_type'] as String?,
            paymentMethod: row['payment_method'] as String,
            title: row['title'] as String,
            providerName: row['provider_name'] as String,
            personId: row['person_id'] as int?,
            principalAmount: row['principal_amount'] as int?,
            downPayment: row['down_payment'] as int?,
            upfrontFee: row['upfront_fee'] as int?,
            interestRate: row['interest_rate'] as double?,
            disbursementDate: row['disbursement_date'] as int?,
            defaultAccountId: row['default_account_id'] as int?,
            loanTxId: row['loan_tx_id'] as int?,
            totalAmount: row['total_amount'] as int,
            totalCount: row['total_count'] as int,
            guaranteeType: row['guarantee_type'] as String,
            guarantorName: row['guarantor_name'] as String?,
            referenceCode: row['reference_code'] as String?,
            intervalType: row['interval_type'] as String,
            penaltyRate: row['penalty_rate'] as double?,
            reminderDaysJson: row['reminder_days_json'] as String,
            isCompleted: (row['is_completed'] as int) != 0,
            status: row['status'] as String,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [planId]);
  }

  @override
  Future<BillOccurrence?> getBillOccurrenceById(int id) async {
    return _queryAdapter.query('SELECT * FROM bill_occurrences WHERE id = ?1',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?),
        arguments: [id]);
  }

  @override
  Future<List<InstallmentPayment>> getInstallmentPaymentsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM installment_payments WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => InstallmentPayment(
            id: row['id'] as int?,
            installmentId: row['installment_id'] as int,
            amount: row['amount'] as int,
            paidDate: row['paid_date'] as int,
            isEarlySettlement: (row['is_early_settlement'] as int) != 0,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?,
            createdAt: row['created_at'] as int),
        arguments: [receiptPath]);
  }

  @override
  Future<List<BillOccurrence>> getOccurrencesByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM bill_occurrences WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => BillOccurrence(
            id: row['id'] as int?,
            billId: row['bill_id'] as int,
            periodKey: row['period_key'] as String,
            dueDate: row['due_date'] as int,
            expectedAmount: row['expected_amount'] as int,
            paidAmount: row['paid_amount'] as int,
            status: row['status'] as String,
            paidDate: row['paid_date'] as int?,
            trackingCode: row['tracking_code'] as String?,
            receiptPath: row['receipt_path'] as String?,
            linkedAccountTxId: row['linked_account_tx_id'] as int?,
            note: row['note'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<AccountTransaction>> getTransactionsByReceiptPath(
      String receiptPath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM transactions WHERE receipt_path = ?1',
        mapper: (Map<String, Object?> row) => AccountTransaction(
            id: row['id'] as int?,
            accountId: row['account_id'] as int,
            toAccountId: row['to_account_id'] as int?,
            categoryId: row['category_id'] as int?,
            type: row['type'] as String,
            amount: row['amount'] as int,
            dateEpoch: row['date_epoch'] as int,
            note: row['note'] as String?,
            receiptPath: row['receipt_path'] as String?),
        arguments: [receiptPath]);
  }

  @override
  Future<List<PlanAttachment>> getAttachmentsByFilePath(String filePath) async {
    return _queryAdapter.queryList(
        'SELECT * FROM plan_attachments WHERE file_path = ?1',
        mapper: (Map<String, Object?> row) => PlanAttachment(
            id: row['id'] as int?,
            planId: row['plan_id'] as int?,
            billId: row['bill_id'] as int?,
            kind: row['kind'] as String,
            title: row['title'] as String?,
            filePath: row['file_path'] as String,
            createdAt: row['created_at'] as int),
        arguments: [filePath]);
  }

  @override
  Future<int> insertCheque(Cheque cheque) {
    return _chequeInsertionAdapter.insertAndReturnId(
        cheque, OnConflictStrategy.abort);
  }

  @override
  Future<void> insertCheques(List<Cheque> cheques) async {
    await _chequeInsertionAdapter.insertList(cheques, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAccountTransaction(AccountTransaction transaction) {
    return _accountTransactionInsertionAdapter.insertAndReturnId(
        transaction, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertInstallmentPayment(InstallmentPayment payment) {
    return _installmentPaymentInsertionAdapter.insertAndReturnId(
        payment, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateCheque(Cheque cheque) async {
    await _chequeUpdateAdapter.update(cheque, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateInstallment(Installment installment) async {
    await _installmentUpdateAdapter.update(
        installment, OnConflictStrategy.abort);
  }

  @override
  Future<void> updatePlan(InstallmentPlan plan) async {
    await _installmentPlanUpdateAdapter.update(plan, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateBillOccurrence(BillOccurrence occurrence) async {
    await _billOccurrenceUpdateAdapter.update(
        occurrence, OnConflictStrategy.abort);
  }

  @override
  Future<void> passChequeAtomic(
    int chequeId,
    int? accountId,
    int passDateEpoch,
    String? txNote,
    String? note,
    int createdAt,
  ) async {
    if (database is sqflite.Transaction) {
      await super.passChequeAtomic(
          chequeId, accountId, passDateEpoch, txNote, note, createdAt);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.chequeDao.passChequeAtomic(
            chequeId, accountId, passDateEpoch, txNote, note, createdAt);
      });
    }
  }

  @override
  Future<void> revertChequeToPendingAtomic(int chequeId) async {
    if (database is sqflite.Transaction) {
      await super.revertChequeToPendingAtomic(chequeId);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.chequeDao
            .revertChequeToPendingAtomic(chequeId);
      });
    }
  }

  @override
  Future<void> updateChequeStatusAtomic(
    int chequeId,
    String newStatus,
    String? note,
  ) async {
    if (database is sqflite.Transaction) {
      await super.updateChequeStatusAtomic(chequeId, newStatus, note);
    } else {
      await (database as sqflite.Database)
          .transaction<void>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        await transactionDatabase.chequeDao
            .updateChequeStatusAtomic(chequeId, newStatus, note);
      });
    }
  }

  @override
  Future<String> deleteChequeAndCollectReceiptAtomic(int chequeId) async {
    if (database is sqflite.Transaction) {
      return super.deleteChequeAndCollectReceiptAtomic(chequeId);
    } else {
      return (database as sqflite.Database)
          .transaction<String>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.chequeDao
            .deleteChequeAndCollectReceiptAtomic(chequeId);
      });
    }
  }
}

class _$SmsSyncDao extends SmsSyncDao {
  _$SmsSyncDao(
    this.database,
    this.changeListener,
  )   : _queryAdapter = QueryAdapter(database),
        _smsSyncStateInsertionAdapter = InsertionAdapter(
            database,
            'sms_sync_state',
            (SmsSyncState item) => <String, Object?>{
                  'id': item.id,
                  'last_scanned_sms_epoch': item.lastScannedSmsEpoch,
                  'last_sync_completed_at': item.lastSyncCompletedAt
                }),
        _discoveredBankSenderInsertionAdapter = InsertionAdapter(
            database,
            'sms_bank_sources',
            (DiscoveredBankSender item) => <String, Object?>{
                  'id': item.id,
                  'sender_address': item.senderAddress,
                  'bank_key': item.bankKey,
                  'bank_display_name': item.bankDisplayName,
                  'last_seen_epoch': item.lastSeenEpoch
                }),
        _accountInsertionAdapter = InsertionAdapter(
            database,
            'accounts',
            (Account item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'card_number': item.cardNumber,
                  'initial_balance': item.initialBalance,
                  'current_balance': item.currentBalance,
                  'color_hex': item.colorHex,
                  'include_in_total': item.includeInTotal ? 1 : 0,
                  'is_archived': item.isArchived ? 1 : 0,
                  'is_manual': item.isManual ? 1 : 0,
                  'sync_from_sms': item.syncFromSms ? 1 : 0,
                  'sort_order': item.sortOrder,
                  'bank_key': item.bankKey,
                  'account_identifier': item.accountIdentifier,
                  'last_sms_sync_epoch': item.lastSmsSyncEpoch
                }),
        _discoveredBankSenderUpdateAdapter = UpdateAdapter(
            database,
            'sms_bank_sources',
            ['id'],
            (DiscoveredBankSender item) => <String, Object?>{
                  'id': item.id,
                  'sender_address': item.senderAddress,
                  'bank_key': item.bankKey,
                  'bank_display_name': item.bankDisplayName,
                  'last_seen_epoch': item.lastSeenEpoch
                }),
        _accountUpdateAdapter = UpdateAdapter(
            database,
            'accounts',
            ['id'],
            (Account item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'card_number': item.cardNumber,
                  'initial_balance': item.initialBalance,
                  'current_balance': item.currentBalance,
                  'color_hex': item.colorHex,
                  'include_in_total': item.includeInTotal ? 1 : 0,
                  'is_archived': item.isArchived ? 1 : 0,
                  'is_manual': item.isManual ? 1 : 0,
                  'sync_from_sms': item.syncFromSms ? 1 : 0,
                  'sort_order': item.sortOrder,
                  'bank_key': item.bankKey,
                  'account_identifier': item.accountIdentifier,
                  'last_sms_sync_epoch': item.lastSmsSyncEpoch
                });

  final sqflite.DatabaseExecutor database;

  final StreamController<String> changeListener;

  final QueryAdapter _queryAdapter;

  final InsertionAdapter<SmsSyncState> _smsSyncStateInsertionAdapter;

  final InsertionAdapter<DiscoveredBankSender>
      _discoveredBankSenderInsertionAdapter;

  final InsertionAdapter<Account> _accountInsertionAdapter;

  final UpdateAdapter<DiscoveredBankSender> _discoveredBankSenderUpdateAdapter;

  final UpdateAdapter<Account> _accountUpdateAdapter;

  @override
  Future<SmsSyncState?> getSmsSyncState() async {
    return _queryAdapter.query(
        'SELECT * FROM sms_sync_state WHERE id = 1 LIMIT 1',
        mapper: (Map<String, Object?> row) => SmsSyncState(
            id: row['id'] as int,
            lastScannedSmsEpoch: row['last_scanned_sms_epoch'] as int,
            lastSyncCompletedAt: row['last_sync_completed_at'] as int));
  }

  @override
  Future<List<DiscoveredBankSender>> getAllDiscoveredSenders() async {
    return _queryAdapter.queryList(
        'SELECT * FROM sms_bank_sources ORDER BY last_seen_epoch DESC',
        mapper: (Map<String, Object?> row) => DiscoveredBankSender(
            id: row['id'] as int?,
            senderAddress: row['sender_address'] as String,
            bankKey: row['bank_key'] as String,
            bankDisplayName: row['bank_display_name'] as String,
            lastSeenEpoch: row['last_seen_epoch'] as int));
  }

  @override
  Future<DiscoveredBankSender?> findDiscoveredSenderByAddress(
      String senderAddress) async {
    return _queryAdapter.query(
        'SELECT * FROM sms_bank_sources WHERE sender_address = ?1 LIMIT 1',
        mapper: (Map<String, Object?> row) => DiscoveredBankSender(
            id: row['id'] as int?,
            senderAddress: row['sender_address'] as String,
            bankKey: row['bank_key'] as String,
            bankDisplayName: row['bank_display_name'] as String,
            lastSeenEpoch: row['last_seen_epoch'] as int),
        arguments: [senderAddress]);
  }

  @override
  Future<List<Account>> getActiveAccounts() async {
    return _queryAdapter.queryList(
        'SELECT * FROM accounts WHERE is_archived = 0 ORDER BY id ASC',
        mapper: (Map<String, Object?> row) => Account(
            id: row['id'] as int?,
            name: row['name'] as String,
            cardNumber: row['card_number'] as String?,
            initialBalance: row['initial_balance'] as int,
            currentBalance: row['current_balance'] as int,
            colorHex: row['color_hex'] as String,
            includeInTotal: (row['include_in_total'] as int) != 0,
            isArchived: (row['is_archived'] as int) != 0,
            isManual: (row['is_manual'] as int) != 0,
            syncFromSms: (row['sync_from_sms'] as int) != 0,
            sortOrder: row['sort_order'] as int,
            bankKey: row['bank_key'] as String?,
            accountIdentifier: row['account_identifier'] as String?,
            lastSmsSyncEpoch: row['last_sms_sync_epoch'] as int?));
  }

  @override
  Future<void> clearSmsSyncState() async {
    await _queryAdapter.queryNoReturn('DELETE FROM sms_sync_state');
  }

  @override
  Future<void> clearDiscoveredSenders() async {
    await _queryAdapter.queryNoReturn('DELETE FROM sms_bank_sources');
  }

  @override
  Future<void> deleteNonManualAccountsWithoutTransactions() async {
    await _queryAdapter.queryNoReturn(
        'DELETE FROM accounts WHERE is_manual = 0 AND id NOT IN (SELECT DISTINCT account_id FROM transactions) AND id NOT IN (SELECT DISTINCT to_account_id FROM transactions WHERE to_account_id IS NOT NULL)');
  }

  @override
  Future<void> clearNonManualAccountsSyncEpoch() async {
    await _queryAdapter.queryNoReturn(
        'UPDATE accounts SET last_sms_sync_epoch = NULL WHERE is_manual = 0 AND last_sms_sync_epoch IS NOT NULL');
  }

  @override
  Future<void> upsertSmsSyncState(SmsSyncState state) async {
    await _smsSyncStateInsertionAdapter.insert(
        state, OnConflictStrategy.replace);
  }

  @override
  Future<int> insertDiscoveredSender(DiscoveredBankSender sender) {
    return _discoveredBankSenderInsertionAdapter.insertAndReturnId(
        sender, OnConflictStrategy.abort);
  }

  @override
  Future<int> insertAccount(Account account) {
    return _accountInsertionAdapter.insertAndReturnId(
        account, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateDiscoveredSender(DiscoveredBankSender sender) async {
    await _discoveredBankSenderUpdateAdapter.update(
        sender, OnConflictStrategy.abort);
  }

  @override
  Future<void> updateAccount(Account account) async {
    await _accountUpdateAdapter.update(account, OnConflictStrategy.abort);
  }

  @override
  Future<SmsSyncDbApplyResult> applyDiscoveredBalancesAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
  ) async {
    if (database is sqflite.Transaction) {
      return super.applyDiscoveredBalancesAtomic(discoveredSenders,
          accountSnapshots, maxScannedSmsEpoch, syncCompletedAt);
    } else {
      return (database as sqflite.Database)
          .transaction<SmsSyncDbApplyResult>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.smsSyncDao.applyDiscoveredBalancesAtomic(
            discoveredSenders,
            accountSnapshots,
            maxScannedSmsEpoch,
            syncCompletedAt);
      });
    }
  }

  @override
  Future<SmsSyncDbApplyResult> applyDiscoveredBalancesInWindowAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
    int newAccountSinceEpoch,
  ) async {
    if (database is sqflite.Transaction) {
      return super.applyDiscoveredBalancesInWindowAtomic(
          discoveredSenders,
          accountSnapshots,
          maxScannedSmsEpoch,
          syncCompletedAt,
          newAccountSinceEpoch);
    } else {
      return (database as sqflite.Database)
          .transaction<SmsSyncDbApplyResult>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.smsSyncDao
            .applyDiscoveredBalancesInWindowAtomic(
                discoveredSenders,
                accountSnapshots,
                maxScannedSmsEpoch,
                syncCompletedAt,
                newAccountSinceEpoch);
      });
    }
  }

  @override
  Future<SmsSyncDbApplyResult> applyBalancesForExistingAccountsAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
  ) async {
    if (database is sqflite.Transaction) {
      return super.applyBalancesForExistingAccountsAtomic(discoveredSenders,
          accountSnapshots, maxScannedSmsEpoch, syncCompletedAt);
    } else {
      return (database as sqflite.Database)
          .transaction<SmsSyncDbApplyResult>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.smsSyncDao
            .applyBalancesForExistingAccountsAtomic(discoveredSenders,
                accountSnapshots, maxScannedSmsEpoch, syncCompletedAt);
      });
    }
  }

  @override
  Future<SmsSyncDbApplyResult> resetAndApplyDiscoveredBalancesAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
  ) async {
    if (database is sqflite.Transaction) {
      return super.resetAndApplyDiscoveredBalancesAtomic(discoveredSenders,
          accountSnapshots, maxScannedSmsEpoch, syncCompletedAt);
    } else {
      return (database as sqflite.Database)
          .transaction<SmsSyncDbApplyResult>((transaction) async {
        final transactionDatabase = _$AppDatabase(changeListener)
          ..database = transaction;
        return transactionDatabase.smsSyncDao
            .resetAndApplyDiscoveredBalancesAtomic(discoveredSenders,
                accountSnapshots, maxScannedSmsEpoch, syncCompletedAt);
      });
    }
  }
}
