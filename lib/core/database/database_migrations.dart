import 'package:floor/floor.dart';

abstract final class DatabaseMigrations {
  static final Migration migration1To2 = Migration(1, 2, (database) async {
    await database.execute('PRAGMA foreign_keys = OFF;');

    await database.execute('DROP TABLE IF EXISTS installments;');
    await database.execute('DROP TABLE IF EXISTS installment_plans;');
    await database.execute('DROP TABLE IF EXISTS persons;');
    await database.execute('DROP TABLE IF EXISTS accounts;');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `accounts` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `name` TEXT NOT NULL,
        `card_number` TEXT,
        `initial_balance` INTEGER NOT NULL,
        `current_balance` INTEGER NOT NULL,
        `color_hex` TEXT NOT NULL,
        `include_in_total` INTEGER NOT NULL,
        `is_archived` INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `categories` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `name` TEXT NOT NULL,
        `type` TEXT NOT NULL,
        `icon_name` TEXT NOT NULL,
        `color_hex` TEXT NOT NULL,
        `monthly_budget` INTEGER
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `transactions` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `account_id` INTEGER NOT NULL,
        `to_account_id` INTEGER,
        `category_id` INTEGER,
        `type` TEXT NOT NULL,
        `amount` INTEGER NOT NULL,
        `date_epoch` INTEGER NOT NULL,
        `note` TEXT,
        `receipt_path` TEXT,
        FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE RESTRICT,
        FOREIGN KEY (`to_account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE RESTRICT,
        FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_transactions_date_epoch` ON `transactions` (`date_epoch`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `persons` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `name` TEXT NOT NULL,
        `phone` TEXT,
        `card_number` TEXT,
        `iban` TEXT,
        `group_tag` TEXT NOT NULL,
        `include_in_net_worth` INTEGER NOT NULL,
        `created_at` INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `settlement_checkpoints` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `person_id` INTEGER NOT NULL,
        `settled_at` INTEGER NOT NULL,
        `note` TEXT,
        FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_settlement_checkpoints_person_id` ON `settlement_checkpoints` (`person_id`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `person_entries` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `person_id` INTEGER NOT NULL,
        `type` TEXT NOT NULL,
        `amount` INTEGER NOT NULL,
        `title` TEXT NOT NULL,
        `note` TEXT,
        `entry_date` INTEGER NOT NULL,
        `due_date` INTEGER,
        `tracking_code` TEXT,
        `receipt_path` TEXT,
        `linked_account_tx_id` INTEGER,
        `settlement_id` INTEGER,
        FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE,
        FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL,
        FOREIGN KEY (`settlement_id`) REFERENCES `settlement_checkpoints` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_person_entries_person_id` ON `person_entries` (`person_id`)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_person_entries_entry_date` ON `person_entries` (`entry_date`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `person_entry_items` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `entry_id` INTEGER NOT NULL,
        `item_title` TEXT NOT NULL,
        `item_amount` INTEGER NOT NULL,
        FOREIGN KEY (`entry_id`) REFERENCES `person_entries` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_person_entry_items_entry_id` ON `person_entry_items` (`entry_id`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `installment_plans` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `category` TEXT NOT NULL,
        `title` TEXT NOT NULL,
        `provider_name` TEXT NOT NULL,
        `person_id` INTEGER,
        `total_amount` INTEGER NOT NULL,
        `total_count` INTEGER NOT NULL,
        `guarantee_type` TEXT NOT NULL,
        `guarantor_name` TEXT,
        `reference_code` TEXT,
        `interval_type` TEXT NOT NULL,
        `penalty_rate` REAL,
        `reminder_days_json` TEXT NOT NULL,
        `is_completed` INTEGER NOT NULL,
        `created_at` INTEGER NOT NULL,
        FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `installments` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `plan_id` INTEGER NOT NULL,
        `installment_number` INTEGER NOT NULL,
        `amount` INTEGER NOT NULL,
        `paid_amount` INTEGER NOT NULL,
        `waived_amount` INTEGER NOT NULL,
        `due_date` INTEGER NOT NULL,
        `cheque_sayadi_id` TEXT,
        `note` TEXT,
        FOREIGN KEY (`plan_id`) REFERENCES `installment_plans` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_installments_plan_id` ON `installments` (`plan_id`)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_installments_due_date` ON `installments` (`due_date`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `installment_payments` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `installment_id` INTEGER NOT NULL,
        `amount` INTEGER NOT NULL,
        `paid_date` INTEGER NOT NULL,
        `is_early_settlement` INTEGER NOT NULL,
        `tracking_code` TEXT,
        `receipt_path` TEXT,
        `linked_account_tx_id` INTEGER,
        `note` TEXT,
        `created_at` INTEGER NOT NULL,
        FOREIGN KEY (`installment_id`) REFERENCES `installments` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE,
        FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_installment_payments_installment_id` ON `installment_payments` (`installment_id`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `recurring_bills` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `title` TEXT NOT NULL,
        `category_id` INTEGER,
        `default_amount` INTEGER NOT NULL,
        `is_variable_amount` INTEGER NOT NULL,
        `billing_cycle` TEXT NOT NULL,
        `due_day_of_month` INTEGER NOT NULL,
        `person_id` INTEGER,
        `default_account_id` INTEGER,
        `reminder_days_json` TEXT NOT NULL,
        `start_date` INTEGER NOT NULL,
        `end_date` INTEGER,
        `is_active` INTEGER NOT NULL,
        `created_at` INTEGER NOT NULL,
        FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL,
        FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL,
        FOREIGN KEY (`default_account_id`) REFERENCES `accounts` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `bill_occurrences` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `bill_id` INTEGER NOT NULL,
        `period_key` TEXT NOT NULL,
        `due_date` INTEGER NOT NULL,
        `expected_amount` INTEGER NOT NULL,
        `paid_amount` INTEGER NOT NULL,
        `status` TEXT NOT NULL,
        `paid_date` INTEGER,
        `tracking_code` TEXT,
        `receipt_path` TEXT,
        `linked_account_tx_id` INTEGER,
        `note` TEXT,
        FOREIGN KEY (`bill_id`) REFERENCES `recurring_bills` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE,
        FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_bill_occurrences_bill_id` ON `bill_occurrences` (`bill_id`)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_bill_occurrences_due_date` ON `bill_occurrences` (`due_date`)',
    );
    await database.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS `index_bill_occurrences_bill_id_period_key` ON `bill_occurrences` (`bill_id`, `period_key`)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `cheques` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `type` TEXT NOT NULL,
        `sayadi_id` TEXT,
        `amount` INTEGER NOT NULL,
        `due_date` INTEGER NOT NULL,
        `bank_name` TEXT NOT NULL,
        `person_id` INTEGER,
        `installment_id` INTEGER,
        `status` TEXT NOT NULL,
        `linked_account_tx_id` INTEGER,
        `receipt_path` TEXT,
        `note` TEXT,
        FOREIGN KEY (`person_id`) REFERENCES `persons` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL,
        FOREIGN KEY (`installment_id`) REFERENCES `installments` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL,
        FOREIGN KEY (`linked_account_tx_id`) REFERENCES `transactions` (`id`) ON UPDATE NO ACTION ON DELETE SET NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_cheques_due_date` ON `cheques` (`due_date`)',
    );

    await database.execute('PRAGMA foreign_keys = ON;');
  });

  static final Migration migration2To3 = Migration(2, 3, (database) async {
    await database.execute('ALTER TABLE accounts ADD COLUMN bank_key TEXT;');
    await database.execute(
      'ALTER TABLE accounts ADD COLUMN account_identifier TEXT;',
    );
    await database.execute(
      'ALTER TABLE accounts ADD COLUMN last_sms_sync_epoch INTEGER;',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `sms_bank_sources` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `sender_address` TEXT NOT NULL,
        `bank_key` TEXT NOT NULL,
        `bank_display_name` TEXT NOT NULL,
        `last_seen_epoch` INTEGER NOT NULL
      )
    ''');
    await database.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS `index_sms_bank_sources_sender_address` ON `sms_bank_sources` (`sender_address`)',
    );
  });

  static final Migration migration3To4 = Migration(3, 4, (database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS `sms_sync_state` (
        `id` INTEGER NOT NULL,
        `last_scanned_sms_epoch` INTEGER NOT NULL,
        `last_sync_completed_at` INTEGER NOT NULL,
        PRIMARY KEY (`id`)
      )
    ''');
  });

  static final Migration migration4To5 = Migration(4, 5, (database) async {
    await database.execute('DELETE FROM sms_sync_state;');
    await database.execute('DELETE FROM sms_bank_sources;');
    await database.execute('''
      DELETE FROM accounts
      WHERE last_sms_sync_epoch IS NOT NULL
        AND id NOT IN (SELECT DISTINCT account_id FROM transactions)
        AND id NOT IN (
          SELECT DISTINCT to_account_id
          FROM transactions
          WHERE to_account_id IS NOT NULL
        )
        AND id NOT IN (
          SELECT DISTINCT default_account_id
          FROM recurring_bills
          WHERE default_account_id IS NOT NULL
        );
    ''');
    await database.execute('''
      UPDATE accounts
      SET last_sms_sync_epoch = NULL
      WHERE last_sms_sync_epoch IS NOT NULL;
    ''');
  });

  static final Migration migration5To6 = Migration(5, 6, (database) async {
    await database.execute(
      'ALTER TABLE accounts ADD COLUMN is_manual INTEGER NOT NULL DEFAULT 0;',
    );
    await database.execute('''
      UPDATE accounts
      SET is_manual = 1
      WHERE bank_key IS NULL AND last_sms_sync_epoch IS NULL;
    ''');
  });

  static final Migration migration6To7 = Migration(6, 7, (database) async {
    await database.execute(
      'ALTER TABLE accounts ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0;',
    );
  });

  static final Migration migration7To8 = Migration(7, 8, (database) async {
    await database.execute(
      'ALTER TABLE accounts ADD COLUMN sync_from_sms INTEGER NOT NULL DEFAULT 0;',
    );
    await database.execute('''
      UPDATE accounts
      SET sync_from_sms = 1
      WHERE is_manual = 0
         OR bank_key IS NOT NULL
         OR account_identifier IS NOT NULL
         OR last_sms_sync_epoch IS NOT NULL;
    ''');
  });

  static final Migration migration8To9 = Migration(8, 9, (database) async {
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN sub_type TEXT;',
    );
    await database.execute(
      "ALTER TABLE installment_plans ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'MANUAL';",
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN principal_amount INTEGER;',
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN down_payment INTEGER;',
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN upfront_fee INTEGER;',
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN interest_rate REAL;',
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN disbursement_date INTEGER;',
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN default_account_id INTEGER REFERENCES accounts(id) ON DELETE SET NULL;',
    );
    await database.execute(
      "ALTER TABLE installment_plans ADD COLUMN status TEXT NOT NULL DEFAULT 'ACTIVE';",
    );
    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN note TEXT;',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `plan_guarantees` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `plan_id` INTEGER NOT NULL,
        `guarantee_type` TEXT NOT NULL,
        `name` TEXT,
        `phone` TEXT,
        `amount` INTEGER,
        `sayadi_id` TEXT,
        `note` TEXT,
        FOREIGN KEY (`plan_id`) REFERENCES `installment_plans` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_plan_guarantees_plan_id` ON `plan_guarantees` (`plan_id`)',
    );

    await database.execute('''
      UPDATE installment_plans
      SET category = 'PERSONAL_INSTALLMENT',
          sub_type = COALESCE(sub_type, 'HOME_FUND')
      WHERE category = 'HOME_FUND';
    ''');

    await database.execute('''
      UPDATE installment_plans
      SET status = 'COMPLETED'
      WHERE is_completed = 1;
    ''');

    await database.execute('''
      INSERT INTO plan_guarantees (plan_id, guarantee_type, name)
      SELECT id, guarantee_type, guarantor_name
      FROM installment_plans
      WHERE guarantee_type IS NOT NULL AND guarantee_type != 'NONE';
    ''');
  });

  static final Migration migration9To10 = Migration(9, 10, (database) async {
    await database.execute(
      "ALTER TABLE recurring_bills ADD COLUMN bill_kind TEXT NOT NULL DEFAULT 'UTILITY';",
    );
    await database.execute(
      'ALTER TABLE recurring_bills ADD COLUMN bill_identifier TEXT;',
    );
    await database.execute(
      "ALTER TABLE recurring_bills ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'MANUAL';",
    );
    await database.execute(
      'ALTER TABLE recurring_bills ADD COLUMN active_months_mask INTEGER NOT NULL DEFAULT 4095;',
    );
    await database.execute(
      'ALTER TABLE recurring_bills ADD COLUMN renewal_reminder_days INTEGER;',
    );
    await database.execute(
      'ALTER TABLE recurring_bills ADD COLUMN note TEXT;',
    );
  });

  static final Migration migration10To11 = Migration(10, 11, (database) async {
    await database.execute(
      'ALTER TABLE cheques ADD COLUMN account_id INTEGER REFERENCES accounts(id) ON DELETE SET NULL;',
    );
    await database.execute(
      'ALTER TABLE cheques ADD COLUMN bill_occurrence_id INTEGER REFERENCES bill_occurrences(id) ON DELETE SET NULL;',
    );
    await database.execute(
      'ALTER TABLE cheques ADD COLUMN is_sayad_registered INTEGER NOT NULL DEFAULT 1;',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS index_cheques_installment_id ON cheques (installment_id);',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS index_cheques_bill_occurrence_id ON cheques (bill_occurrence_id);',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS index_cheques_account_id ON cheques (account_id);',
    );

    await database.execute(
      'ALTER TABLE installment_plans ADD COLUMN loan_tx_id INTEGER REFERENCES transactions(id) ON DELETE SET NULL;',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS `plan_attachments` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT,
        `plan_id` INTEGER,
        `bill_id` INTEGER,
        `kind` TEXT NOT NULL,
        `title` TEXT,
        `file_path` TEXT NOT NULL,
        `created_at` INTEGER NOT NULL,
        FOREIGN KEY (`plan_id`) REFERENCES `installment_plans` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE,
        FOREIGN KEY (`bill_id`) REFERENCES `recurring_bills` (`id`) ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_plan_attachments_plan_id` ON `plan_attachments` (`plan_id`)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS `index_plan_attachments_bill_id` ON `plan_attachments` (`bill_id`)',
    );
  });

  static final Migration migration11To12 = Migration(11, 12, (database) async {
    await database.execute(
      'ALTER TABLE person_entries ADD COLUMN target_entry_id INTEGER REFERENCES person_entries(id) ON DELETE SET NULL;',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS index_person_entries_target_entry_id ON person_entries (target_entry_id);',
    );
  });
}
