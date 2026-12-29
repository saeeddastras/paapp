import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/cheques/data/datasources/cheque_local_datasource.dart';
import 'package:paapp/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:paapp/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:paapp/features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/persons/data/datasources/person_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AccountLocalDataSource>()) {
      Get.lazyPut(
        () => AccountLocalDataSource(Get.find<AppDatabase>().accountDao),
      );
    }
    if (!Get.isRegistered<InstallmentLocalDataSource>()) {
      Get.lazyPut(
        () => InstallmentLocalDataSource(
          Get.find<AppDatabase>().installmentDao,
        ),
      );
    }
    if (!Get.isRegistered<PersonLocalDataSource>()) {
      Get.lazyPut(
        () => PersonLocalDataSource(Get.find<AppDatabase>().personDao),
      );
    }
    if (!Get.isRegistered<RecurringBillLocalDataSource>()) {
      Get.lazyPut(
        () => RecurringBillLocalDataSource(
          Get.find<AppDatabase>().recurringBillDao,
        ),
      );
    }
    if (!Get.isRegistered<ChequeLocalDataSource>()) {
      Get.lazyPut(
        () => ChequeLocalDataSource(Get.find<AppDatabase>().chequeDao),
      );
    }
    if (!Get.isRegistered<DashboardRepository>()) {
      Get.lazyPut<DashboardRepository>(
        () => DashboardRepositoryImpl(
          accountLocalDataSource: Get.find<AccountLocalDataSource>(),
          installmentLocalDataSource: Get.find<InstallmentLocalDataSource>(),
          personLocalDataSource: Get.find<PersonLocalDataSource>(),
          recurringBillLocalDataSource:
              Get.find<RecurringBillLocalDataSource>(),
          chequeLocalDataSource: Get.find<ChequeLocalDataSource>(),
        ),
      );
    }
    if (!Get.isRegistered<GetDashboardSummaryUseCase>()) {
      Get.lazyPut(() => GetDashboardSummaryUseCase(Get.find()));
    }
    if (!Get.isRegistered<DashboardController>()) {
      Get.lazyPut(
        () => DashboardController(
          getDashboardSummaryUseCase: Get.find(),
          themeService: Get.find<ThemeService>(),
          privacyService: Get.isRegistered<PrivacyService>()
              ? Get.find<PrivacyService>()
              : null,
          smsBalanceSyncService: Get.isRegistered<SmsBalanceSyncService>()
              ? Get.find<SmsBalanceSyncService>()
              : null,
          notificationService: Get.isRegistered<NotificationService>()
              ? Get.find<NotificationService>()
              : null,
        ),
      );
    }
  }
}
