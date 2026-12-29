import 'package:get/get.dart';
import 'package:paapp/features/sms_sync/domain/usecases/sync_bank_balances_from_sms_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/controllers/sms_startup_sync_controller.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class SmsStartupSyncBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => SmsStartupSyncController(
        syncUseCase: Get.find<SyncBankBalancesFromSmsUseCase>(),
        syncService: Get.isRegistered<SmsBalanceSyncService>()
            ? Get.find<SmsBalanceSyncService>()
            : null,
      ),
    );
  }
}
