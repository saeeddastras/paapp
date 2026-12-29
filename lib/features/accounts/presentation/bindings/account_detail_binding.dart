import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_account_monthly_report_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_account_usecase.dart';
import 'package:paapp/features/accounts/presentation/controllers/account_detail_controller.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class AccountDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => AccountLocalDataSource(Get.find<AppDatabase>().accountDao),
    );
    Get.lazyPut<AccountRepository>(
      () => AccountRepositoryImpl(
        Get.find(),
        smsInboxDataSource: Get.isRegistered<SmsInboxDataSource>()
            ? Get.find<SmsInboxDataSource>()
            : null,
        smsSyncLocalDataSource: Get.isRegistered<SmsSyncLocalDataSource>()
            ? Get.find<SmsSyncLocalDataSource>()
            : null,
      ),
    );
    Get.lazyPut(() => GetAccountMonthlyReportUseCase(Get.find()));
    Get.lazyPut(() => UpdateAccountUseCase(Get.find()));
    Get.lazyPut(() => DeleteAccountUseCase(Get.find()));
    Get.lazyPut(
      () => AccountDetailController(
        getMonthlyReportUseCase: Get.find<GetAccountMonthlyReportUseCase>(),
        updateAccountUseCase: Get.find<UpdateAccountUseCase>(),
        deleteAccountUseCase: Get.find<DeleteAccountUseCase>(),
        smsBalanceSyncService: Get.isRegistered<SmsBalanceSyncService>()
            ? Get.find<SmsBalanceSyncService>()
            : null,
      ),
    );
  }
}
