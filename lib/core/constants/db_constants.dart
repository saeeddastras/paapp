abstract final class DbConstants {
  static const String databaseName = 'paapp_finance.db';
  static const int databaseVersion = 11;

  static const String accountsTable = 'accounts';
  static const String categoriesTable = 'categories';
  static const String transactionsTable = 'transactions';
  static const String personsTable = 'persons';
  static const String settlementCheckpointsTable = 'settlement_checkpoints';
  static const String personEntriesTable = 'person_entries';
  static const String personEntryItemsTable = 'person_entry_items';
  static const String installmentPlansTable = 'installment_plans';
  static const String planGuaranteesTable = 'plan_guarantees';
  static const String planAttachmentsTable = 'plan_attachments';
  static const String installmentsTable = 'installments';
  static const String installmentPaymentsTable = 'installment_payments';
  static const String recurringBillsTable = 'recurring_bills';
  static const String billOccurrencesTable = 'bill_occurrences';
  static const String chequesTable = 'cheques';
  static const String smsBankSourcesTable = 'sms_bank_sources';
  static const String smsSyncStateTable = 'sms_sync_state';
}
