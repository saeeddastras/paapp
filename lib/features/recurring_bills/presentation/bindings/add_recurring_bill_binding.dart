import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/repositories/bill_reminder_scheduler_impl.dart';
import 'package:paapp/features/recurring_bills/data/repositories/recurring_bill_repository_impl.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/bill_reminder_scheduler.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/create_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_expense_categories_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/get_recurring_bill_detail_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/update_recurring_bill_usecase.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/add_recurring_bill_controller.dart';

class AddRecurringBillBinding extends Bindings {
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

    Get.lazyPut(
      () => CreateRecurringBillUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => UpdateRecurringBillUseCase(Get.find<RecurringBillRepository>()),
    );
    Get.lazyPut(
      () => GetRecurringBillDetailUseCase(Get.find<RecurringBillRepository>()),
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
      () => AddRecurringBillController(
        createBillUseCase: Get.find<CreateRecurringBillUseCase>(),
        updateBillUseCase: Get.find<UpdateRecurringBillUseCase>(),
        getBillDetailUseCase: Get.find<GetRecurringBillDetailUseCase>(),
        syncRemindersUseCase: Get.find<SyncBillRemindersUseCase>(),
        getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
        getAllPersonsUseCase: Get.find<GetAllPersonsUseCase>(),
        getExpenseCategoriesUseCase: Get.find<GetExpenseCategoriesUseCase>(),
      ),
    );
  }
}
