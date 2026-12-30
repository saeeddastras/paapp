import 'dart:async';

import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/datasources/account_dao.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_dao.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/installments/data/datasources/installment_dao.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';
import 'package:paapp/features/persons/data/datasources/person_dao.dart';
import 'package:paapp/features/persons/data/models/person.dart';
import 'package:paapp/features/persons/data/models/person_entry.dart';
import 'package:paapp/features/persons/data/models/person_entry_item.dart';
import 'package:paapp/features/persons/data/models/settlement_checkpoint.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_dao.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_dao.dart';
import 'package:paapp/features/sms_sync/data/models/discovered_bank_sender.dart';
import 'package:paapp/features/sms_sync/data/models/sms_sync_state.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

part 'app_database.g.dart';

@Database(
  version: 12,
  entities: [
    Account,
    Category,
    AccountTransaction,
    Person,
    SettlementCheckpoint,
    PersonEntry,
    PersonEntryItem,
    InstallmentPlan,
    PlanGuarantee,
    PlanAttachment,
    Installment,
    InstallmentPayment,
    RecurringBill,
    BillOccurrence,
    Cheque,
    DiscoveredBankSender,
    SmsSyncState,
  ],
)
abstract class AppDatabase extends FloorDatabase {
  AccountDao get accountDao;
  PersonDao get personDao;
  InstallmentDao get installmentDao;
  RecurringBillDao get recurringBillDao;
  ChequeDao get chequeDao;
  SmsSyncDao get smsSyncDao;
}
