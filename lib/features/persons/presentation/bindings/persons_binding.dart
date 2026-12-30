import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_reminder_scheduler_impl.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/repositories/person_reminder_scheduler.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/close_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_usecase.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';

class PersonsBinding extends Bindings {
  @override
  void dependencies() {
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
    if (!Get.isRegistered<PersonReminderScheduler>() &&
        Get.isRegistered<NotificationService>()) {
      Get.lazyPut<PersonReminderScheduler>(
        () => PersonReminderSchedulerImpl(Get.find<NotificationService>()),
      );
    }
    if (!Get.isRegistered<GetAllPersonsUseCase>()) {
      Get.lazyPut(
        () => GetAllPersonsUseCase(Get.find<PersonRepository>()),
      );
    }
    if (!Get.isRegistered<CreatePersonUseCase>()) {
      Get.lazyPut(
        () => CreatePersonUseCase(Get.find<PersonRepository>()),
      );
    }
    if (!Get.isRegistered<UpdatePersonUseCase>()) {
      Get.lazyPut(
        () => UpdatePersonUseCase(Get.find<PersonRepository>()),
      );
    }
    if (!Get.isRegistered<DeletePersonUseCase>()) {
      Get.lazyPut(
        () => DeletePersonUseCase(Get.find<PersonRepository>()),
      );
    }
    if (!Get.isRegistered<CreatePersonEntryUseCase>()) {
      Get.lazyPut(
        () => CreatePersonEntryUseCase(Get.find<PersonRepository>()),
      );
    }
    if (!Get.isRegistered<CloseSettlementPeriodUseCase>()) {
      Get.lazyPut(
        () => CloseSettlementPeriodUseCase(Get.find<PersonRepository>()),
      );
    }
    if (!Get.isRegistered<SyncPersonRemindersUseCase>() &&
        Get.isRegistered<PersonReminderScheduler>()) {
      Get.lazyPut(
        () => SyncPersonRemindersUseCase(
          Get.find<PersonRepository>(),
          Get.find<PersonReminderScheduler>(),
        ),
      );
    }
    if (!Get.isRegistered<PersonsController>()) {
      Get.lazyPut(
        () => PersonsController(
          getAllPersonsUseCase: Get.find<GetAllPersonsUseCase>(),
          createPersonUseCase: Get.find<CreatePersonUseCase>(),
          updatePersonUseCase: Get.find<UpdatePersonUseCase>(),
          deletePersonUseCase: Get.find<DeletePersonUseCase>(),
          createPersonEntryUseCase: Get.find<CreatePersonEntryUseCase>(),
          closeSettlementPeriodUseCase:
              Get.find<CloseSettlementPeriodUseCase>(),
          getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
          syncRemindersUseCase: Get.isRegistered<SyncPersonRemindersUseCase>()
              ? Get.find<SyncPersonRemindersUseCase>()
              : null,
          imageStorageService: Get.isRegistered<ImageStorageService>()
              ? Get.find<ImageStorageService>()
              : null,
          privacyService: Get.isRegistered<PrivacyService>()
              ? Get.find<PrivacyService>()
              : null,
        ),
      );
    }
  }
}
