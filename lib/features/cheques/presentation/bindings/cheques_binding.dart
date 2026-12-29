import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_local_datasource.dart';
import 'package:paapp/features/cheques/data/repositories/cheque_reminder_scheduler_impl.dart';
import 'package:paapp/features/cheques/data/repositories/cheque_repository_impl.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_reminder_scheduler.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/cheques/domain/usecases/bounce_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/create_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/delete_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/pass_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/revert_cheque_to_pending_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/update_cheque_usecase.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';

class ChequesBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ChequeLocalDataSource>()) {
      Get.lazyPut(
        () => ChequeLocalDataSource(Get.find<AppDatabase>().chequeDao),
      );
    }
    if (!Get.isRegistered<ChequeRepository>()) {
      Get.lazyPut<ChequeRepository>(
        () => ChequeRepositoryImpl(
          Get.find<ChequeLocalDataSource>(),
          imageStorageService: Get.find<ImageStorageService>(),
        ),
      );
    }
    if (!Get.isRegistered<ChequeReminderScheduler>()) {
      Get.lazyPut<ChequeReminderScheduler>(
        () => ChequeReminderSchedulerImpl(Get.find<NotificationService>()),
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

    if (!Get.isRegistered<GetAllChequesUseCase>()) {
      Get.lazyPut(() => GetAllChequesUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<CreateChequeUseCase>()) {
      Get.lazyPut(() => CreateChequeUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<UpdateChequeUseCase>()) {
      Get.lazyPut(() => UpdateChequeUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<PassChequeUseCase>()) {
      Get.lazyPut(() => PassChequeUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<BounceChequeUseCase>()) {
      Get.lazyPut(() => BounceChequeUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<ReturnChequeUseCase>()) {
      Get.lazyPut(() => ReturnChequeUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<RevertChequeToPendingUseCase>()) {
      Get.lazyPut(
        () => RevertChequeToPendingUseCase(Get.find<ChequeRepository>()),
      );
    }
    if (!Get.isRegistered<DeleteChequeUseCase>()) {
      Get.lazyPut(() => DeleteChequeUseCase(Get.find<ChequeRepository>()));
    }
    if (!Get.isRegistered<SyncChequeRemindersUseCase>()) {
      Get.lazyPut(
        () => SyncChequeRemindersUseCase(
          Get.find<ChequeRepository>(),
          Get.find<ChequeReminderScheduler>(),
        ),
      );
    }

    if (!Get.isRegistered<ChequesController>()) {
      Get.lazyPut(
        () => ChequesController(
          getAllChequesUseCase: Get.find<GetAllChequesUseCase>(),
          createChequeUseCase: Get.find<CreateChequeUseCase>(),
          updateChequeUseCase: Get.find<UpdateChequeUseCase>(),
          passChequeUseCase: Get.find<PassChequeUseCase>(),
          bounceChequeUseCase: Get.find<BounceChequeUseCase>(),
          returnChequeUseCase: Get.find<ReturnChequeUseCase>(),
          revertToPendingUseCase: Get.find<RevertChequeToPendingUseCase>(),
          deleteChequeUseCase: Get.find<DeleteChequeUseCase>(),
          syncRemindersUseCase: Get.find<SyncChequeRemindersUseCase>(),
          getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
          getAllPersonsUseCase: Get.find<GetAllPersonsUseCase>(),
          imageStorageService: Get.find<ImageStorageService>(),
          privacyService: Get.isRegistered<PrivacyService>()
              ? Get.find<PrivacyService>()
              : null,
        ),
      );
    }
  }
}
