import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/cheques/presentation/bindings/cheques_binding.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/repositories/installment_repository_impl.dart';
import 'package:paapp/features/installments/data/repositories/reminder_scheduler_impl.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';
import 'package:paapp/features/installments/domain/usecases/get_all_installment_plans_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/bindings/recurring_bills_binding.dart';

class InstallmentsBinding extends Bindings {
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
    if (!Get.isRegistered<GetAllInstallmentPlansUseCase>()) {
      Get.lazyPut(() => GetAllInstallmentPlansUseCase(Get.find()));
    }
    if (!Get.isRegistered<SyncInstallmentRemindersUseCase>()) {
      Get.lazyPut(
        () => SyncInstallmentRemindersUseCase(Get.find(), Get.find()),
      );
    }
    if (!Get.isRegistered<InstallmentsController>()) {
      Get.lazyPut(
        () => InstallmentsController(
          getAllPlansUseCase: Get.find(),
          syncRemindersUseCase: Get.find(),
          privacyService: Get.isRegistered<PrivacyService>()
              ? Get.find<PrivacyService>()
              : null,
        ),
      );
    }

    RecurringBillsBinding().dependencies();
    ChequesBinding().dependencies();
  }
}
