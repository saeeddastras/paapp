import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/create_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/presentation/bindings/cheques_binding.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/repositories/bill_reminder_scheduler_impl.dart';
import 'package:paapp/features/recurring_bills/data/repositories/recurring_bill_repository_impl.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/bill_reminder_scheduler.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/add_bill_attachment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_bill_attachment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/delete_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_bill_attachments_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_expense_categories_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_recurring_bill_detail_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/pay_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/renew_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/rollback_bill_occurrence_payment_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/skip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/toggle_recurring_bill_active_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/unskip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_bill_occurrence_amount_usecase.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bill_detail_controller.dart';

class RecurringBillDetailBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<RecurringBillLocalDataSource>()) {
      Get.lazyPut(
        () => RecurringBillLocalDataSource(
          Get.find<AppDatabase>().recurringBillDao,
        ),
      );
    }
    if (!Get.isRegistered<RecurringBillRepository>()) {
      Get.lazyPut<RecurringBillRepository>(
        () => RecurringBillRepositoryImpl(
          Get.find<RecurringBillLocalDataSource>(),
          imageStorageService: Get.find<ImageStorageService>(),
        ),
      );
    }
    if (!Get.isRegistered<BillReminderScheduler>()) {
      Get.lazyPut<BillReminderScheduler>(
        () => BillReminderSchedulerImpl(Get.find<NotificationService>()),
      );
    }
    if (!Get.isRegistered<AccountLocalDataSource>()) {
      Get.lazyPut(
        () => AccountLocalDataSource(Get.find<AppDatabase>().accountDao),
      );
    }
    if (!Get.isRegistered<AccountRepository>()) {
      Get.lazyPut<AccountRepository>(
        () => AccountRepositoryImpl(Get.find<AccountLocalDataSource>()),
      );
    }
    if (!Get.isRegistered<GetActiveAccountsUseCase>()) {
      Get.lazyPut(
        () => GetActiveAccountsUseCase(Get.find<AccountRepository>()),
      );
    }
    if (!Get.isRegistered<PersonLocalDataSource>()) {
      Get.lazyPut(
        () => PersonLocalDataSource(Get.find<AppDatabase>().personDao),
      );
    }
    if (!Get.isRegistered<PersonRepository>()) {
      Get.lazyPut<PersonRepository>(
        () => PersonRepositoryImpl(
          Get.find<PersonLocalDataSource>(),
          Get.isRegistered<ImageStorageService>()
              ? Get.find<ImageStorageService>()
              : null,
        ),
      );
    }
    if (!Get.isRegistered<GetAllPersonsUseCase>()) {
      Get.lazyPut(() => GetAllPersonsUseCase(Get.find<PersonRepository>()));
    }

    ChequesBinding().dependencies();

    Get.lazyPut(
      () => GetRecurringBillDetailUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => PayBillOccurrenceUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => RollbackBillOccurrencePaymentUseCase(
        Get.find<RecurringBillRepository>(),
      ),
    );
    Get.lazyPut(
      () => SkipBillOccurrenceUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => UnskipBillOccurrenceUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => UpdateBillOccurrenceAmountUseCase(
        Get.find<RecurringBillRepository>(),
      ),
    );
    Get.lazyPut(
      () => RenewRecurringBillUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => ToggleRecurringBillActiveUseCase(
        Get.find<RecurringBillRepository>(),
      ),
    );
    Get.lazyPut(
      () => DeleteRecurringBillUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => GetExpenseCategoriesUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => SyncBillRemindersUseCase(
        Get.find<RecurringBillRepository>(),
        Get.find<BillReminderScheduler>(),
      ),
    );
    Get.lazyPut(
      () => GetBillAttachmentsUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => AddBillAttachmentUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => DeleteBillAttachmentUseCase(Get.find<RecurringBillRepository>()),
    );

    Get.lazyPut(
      () => RecurringBillDetailController(
        getBillDetailUseCase: Get.find<GetRecurringBillDetailUseCase>(),
        payOccurrenceUseCase: Get.find<PayBillOccurrenceUseCase>(),
        rollbackUseCase: Get.find<RollbackBillOccurrencePaymentUseCase>(),
        skipUseCase: Get.find<SkipBillOccurrenceUseCase>(),
        unskipUseCase: Get.find<UnskipBillOccurrenceUseCase>(),
        updateAmountUseCase: Get.find<UpdateBillOccurrenceAmountUseCase>(),
        renewBillUseCase: Get.find<RenewRecurringBillUseCase>(),
        toggleActiveUseCase: Get.find<ToggleRecurringBillActiveUseCase>(),
        deleteBillUseCase: Get.find<DeleteRecurringBillUseCase>(),
        syncRemindersUseCase: Get.find<SyncBillRemindersUseCase>(),
        getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
        getAllPersonsUseCase: Get.find<GetAllPersonsUseCase>(),
        getExpenseCategoriesUseCase: Get.find<GetExpenseCategoriesUseCase>(),
        getBillAttachmentsUseCase: Get.find<GetBillAttachmentsUseCase>(),
        addBillAttachmentUseCase: Get.find<AddBillAttachmentUseCase>(),
        deleteBillAttachmentUseCase: Get.find<DeleteBillAttachmentUseCase>(),
        getAllChequesUseCase: Get.find<GetAllChequesUseCase>(),
        createChequeUseCase: Get.find<CreateChequeUseCase>(),
        returnChequeUseCase: Get.find<ReturnChequeUseCase>(),
        syncChequeRemindersUseCase: Get.find<SyncChequeRemindersUseCase>(),
        imageStorageService: Get.find<ImageStorageService>(),
        privacyService: Get.isRegistered<PrivacyService>()
            ? Get.find<PrivacyService>()
            : null,
      ),
    );
  }
}
