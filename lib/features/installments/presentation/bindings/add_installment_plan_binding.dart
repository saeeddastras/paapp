import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/presentation/bindings/cheques_binding.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/repositories/installment_repository_impl.dart';
import 'package:paapp/features/installments/data/repositories/reminder_scheduler_impl.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';
import 'package:paapp/features/installments/domain/usecases/create_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_plan_usecase.dart';
import 'package:paapp/features/installments/presentation/controllers/add_installment_plan_controller.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';

class AddInstallmentPlanBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<InstallmentLocalDataSource>()) {
      Get.lazyPut(
        () =>
            InstallmentLocalDataSource(Get.find<AppDatabase>().installmentDao),
      );
    }
    if (!Get.isRegistered<InstallmentRepository>()) {
      Get.lazyPut<InstallmentRepository>(
        () => InstallmentRepositoryImpl(
          Get.find(),
          imageStorageService: Get.find<ImageStorageService>(),
        ),
      );
    }
    if (!Get.isRegistered<ReminderScheduler>()) {
      Get.lazyPut<ReminderScheduler>(
        () => ReminderSchedulerImpl(Get.find<NotificationService>()),
      );
    }
    if (!Get.isRegistered<AccountLocalDataSource>()) {
      Get.lazyPut(
        () => AccountLocalDataSource(Get.find<AppDatabase>().accountDao),
      );
    }
    if (!Get.isRegistered<AccountRepository>()) {
      Get.lazyPut<AccountRepository>(() => AccountRepositoryImpl(Get.find()));
    }
    if (!Get.isRegistered<GetActiveAccountsUseCase>()) {
      Get.lazyPut(() => GetActiveAccountsUseCase(Get.find()));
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
      Get.lazyPut(() => GetAllPersonsUseCase(Get.find()));
    }

    ChequesBinding().dependencies();

    Get.lazyPut(() => CreateInstallmentPlanUseCase(Get.find()));
    Get.lazyPut(() => UpdateInstallmentPlanUseCase(Get.find()));
    Get.lazyPut(() => SyncInstallmentRemindersUseCase(Get.find(), Get.find()));
    Get.lazyPut(
      () => AddInstallmentPlanController(
        createPlanUseCase: Get.find<CreateInstallmentPlanUseCase>(),
        updatePlanUseCase: Get.find<UpdateInstallmentPlanUseCase>(),
        syncRemindersUseCase: Get.find<SyncInstallmentRemindersUseCase>(),
        syncChequeRemindersUseCase: Get.find<SyncChequeRemindersUseCase>(),
        getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
        getAllPersonsUseCase: Get.find<GetAllPersonsUseCase>(),
      ),
    );
  }
}
