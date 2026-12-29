import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/accounts/domain/usecases/create_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/delete_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/get_all_accounts_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_account_usecase.dart';
import 'package:paapp/features/accounts/domain/usecases/update_accounts_order_usecase.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class AccountsBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AccountLocalDataSource>()) {
      Get.lazyPut(
        () => AccountLocalDataSource(Get.find<AppDatabase>().accountDao),
      );
    }
    if (!Get.isRegistered<AccountRepository>()) {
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
    }
    if (!Get.isRegistered<GetAllAccountsUseCase>()) {
      Get.lazyPut(() => GetAllAccountsUseCase(Get.find<AccountRepository>()));
    }
    if (!Get.isRegistered<CreateAccountUseCase>()) {
      Get.lazyPut(() => CreateAccountUseCase(Get.find<AccountRepository>()));
    }
    if (!Get.isRegistered<UpdateAccountUseCase>()) {
      Get.lazyPut(() => UpdateAccountUseCase(Get.find<AccountRepository>()));
    }
    if (!Get.isRegistered<UpdateAccountsOrderUseCase>()) {
      Get.lazyPut(
        () => UpdateAccountsOrderUseCase(Get.find<AccountRepository>()),
      );
    }
    if (!Get.isRegistered<DeleteAccountUseCase>()) {
      Get.lazyPut(() => DeleteAccountUseCase(Get.find<AccountRepository>()));
    }
    if (!Get.isRegistered<DeleteAccountsUseCase>()) {
      Get.lazyPut(() => DeleteAccountsUseCase(Get.find<AccountRepository>()));
    }
    if (!Get.isRegistered<AccountsController>()) {
      Get.lazyPut(
        () => AccountsController(
          getAllAccountsUseCase: Get.find<GetAllAccountsUseCase>(),
          createAccountUseCase: Get.find<CreateAccountUseCase>(),
          updateAccountUseCase: Get.find<UpdateAccountUseCase>(),
          updateAccountsOrderUseCase: Get.find<UpdateAccountsOrderUseCase>(),
          deleteAccountUseCase: Get.find<DeleteAccountUseCase>(),
          deleteAccountsUseCase: Get.find<DeleteAccountsUseCase>(),
          privacyService: Get.isRegistered<PrivacyService>()
              ? Get.find<PrivacyService>()
              : null,
          smsBalanceSyncService: Get.isRegistered<SmsBalanceSyncService>()
              ? Get.find<SmsBalanceSyncService>()
              : null,
        ),
      );
    }
  }
}
