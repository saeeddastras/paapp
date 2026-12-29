import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/presentation/bindings/cheques_binding.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/repositories/installment_repository_impl.dart';
import 'package:paapp/features/installments/data/repositories/reminder_scheduler_impl.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/repositories/reminder_scheduler.dart';
import 'package:paapp/features/installments/domain/usecases/add_plan_attachment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/batch_update_sayadi_ids_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/cancel_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/delete_installment_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/delete_plan_attachment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/early_settle_plan_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_installment_payments_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_installment_plan_detail_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/get_plan_attachments_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/pay_installment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/rollback_installment_payment_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/undo_early_settlement_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/update_installment_amount_usecase.dart';
import 'package:paapp/features/installments/presentation/controllers/plan_detail_controller.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/persons/data/repositories/person_repository_impl.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';

class PlanDetailBinding extends Bindings {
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

    Get.lazyPut(() => GetInstallmentPlanDetailUseCase(Get.find()));
    Get.lazyPut(() => GetInstallmentPaymentsUseCase(Get.find()));
    Get.lazyPut(() => PayInstallmentUseCase(Get.find()));
    Get.lazyPut(() => RollbackInstallmentPaymentUseCase(Get.find()));
    Get.lazyPut(() => UpdateInstallmentAmountUseCase(Get.find()));
    Get.lazyPut(() => BatchUpdateSayadiIdsUseCase(Get.find()));
    Get.lazyPut(() => CancelInstallmentPlanUseCase(Get.find()));
    Get.lazyPut(() => EarlySettlePlanUseCase(Get.find()));
    Get.lazyPut(() => UndoEarlySettlementUseCase(Get.find()));
    Get.lazyPut(() => DeleteInstallmentPlanUseCase(Get.find()));
    Get.lazyPut(() => SyncInstallmentRemindersUseCase(Get.find(), Get.find()));
    Get.lazyPut(() => GetPlanAttachmentsUseCase(Get.find()));
    Get.lazyPut(() => AddPlanAttachmentUseCase(Get.find()));
    Get.lazyPut(() => DeletePlanAttachmentUseCase(Get.find()));

    Get.lazyPut(
      () => PlanDetailController(
        getPlanDetailUseCase: Get.find<GetInstallmentPlanDetailUseCase>(),
        getInstallmentPaymentsUseCase:
            Get.find<GetInstallmentPaymentsUseCase>(),
        payInstallmentUseCase: Get.find<PayInstallmentUseCase>(),
        rollbackPaymentUseCase: Get.find<RollbackInstallmentPaymentUseCase>(),
        updateInstallmentAmountUseCase:
            Get.find<UpdateInstallmentAmountUseCase>(),
        batchUpdateSayadiIdsUseCase: Get.find<BatchUpdateSayadiIdsUseCase>(),
        cancelPlanUseCase: Get.find<CancelInstallmentPlanUseCase>(),
        earlySettlePlanUseCase: Get.find<EarlySettlePlanUseCase>(),
        undoEarlySettlementUseCase: Get.find<UndoEarlySettlementUseCase>(),
        deletePlanUseCase: Get.find<DeleteInstallmentPlanUseCase>(),
        syncRemindersUseCase: Get.find<SyncInstallmentRemindersUseCase>(),
        getActiveAccountsUseCase: Get.find<GetActiveAccountsUseCase>(),
        getAllPersonsUseCase: Get.find<GetAllPersonsUseCase>(),
        getPlanAttachmentsUseCase: Get.find<GetPlanAttachmentsUseCase>(),
        addPlanAttachmentUseCase: Get.find<AddPlanAttachmentUseCase>(),
        deletePlanAttachmentUseCase: Get.find<DeletePlanAttachmentUseCase>(),
        getAllChequesUseCase: Get.find<GetAllChequesUseCase>(),
        returnChequeUseCase: Get.find<ReturnChequeUseCase>(),
        syncChequeRemindersUseCase: Get.find<SyncChequeRemindersUseCase>(),
        imageStorageService: Get.find<ImageStorageService>(),
      ),
    );
  }
}
