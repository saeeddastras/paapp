import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/repositories/bill_reminder_scheduler_impl.dart';
import 'package:paapp/features/recurring_bills/data/repositories/recurring_bill_repository_impl.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/bill_reminder_scheduler.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_all_recurring_bills_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/pay_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/skip_bill_occurrence_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/toggle_recurring_bill_active_usecase.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';

class RecurringBillsBinding extends Bindings {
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
    if (!Get.isRegistered<GetAllRecurringBillsUseCase>()) {
      Get.lazyPut(
        () => GetAllRecurringBillsUseCase(Get.find<RecurringBillRepository>()),
      );
    }
    if (!Get.isRegistered<PayBillOccurrenceUseCase>()) {
      Get.lazyPut(
        () => PayBillOccurrenceUseCase(Get.find<RecurringBillRepository>()),
      );
    }
    if (!Get.isRegistered<SkipBillOccurrenceUseCase>()) {
      Get.lazyPut(
        () => SkipBillOccurrenceUseCase(Get.find<RecurringBillRepository>()),
      );
    }
    if (!Get.isRegistered<ToggleRecurringBillActiveUseCase>()) {
      Get.lazyPut(
        () => ToggleRecurringBillActiveUseCase(
          Get.find<RecurringBillRepository>(),
        ),
      );
    }
    if (!Get.isRegistered<SyncBillRemindersUseCase>()) {
      Get.lazyPut(
        () => SyncBillRemindersUseCase(
          Get.find<RecurringBillRepository>(),
          Get.find<BillReminderScheduler>(),
        ),
      );
    }
    if (!Get.isRegistered<RecurringBillsController>()) {
      Get.lazyPut(
        () => RecurringBillsController(
          getAllBillsUseCase: Get.find<GetAllRecurringBillsUseCase>(),
          payOccurrenceUseCase: Get.find<PayBillOccurrenceUseCase>(),
          skipOccurrenceUseCase: Get.find<SkipBillOccurrenceUseCase>(),
          toggleActiveUseCase: Get.find<ToggleRecurringBillActiveUseCase>(),
          syncRemindersUseCase: Get.find<SyncBillRemindersUseCase>(),
          getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
          imageStorageService: Get.find<ImageStorageService>(),
          privacyService: Get.isRegistered<PrivacyService>()
              ? Get.find<PrivacyService>()
              : null,
        ),
      );
    }
  }
}
