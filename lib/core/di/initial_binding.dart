import 'dart:async';

import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/services/alarm_service.dart';
import 'package:paapp/core/services/backup_service.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/data/repositories/sms_sync_repository_impl.dart';
import 'package:paapp/features/sms_sync/domain/repositories/sms_sync_repository.dart';
import 'package:paapp/features/sms_sync/domain/usecases/sync_bank_balances_from_sms_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(PrivacyService(), permanent: true);
    Get.put(ImageStorageService(), permanent: true);
    Get.put(BackupService(), permanent: true);
    final notificationService = Get.put(NotificationService(), permanent: true);
    unawaited(notificationService.init());
    final alarmService = Get.put(AlarmService(), permanent: true);
    unawaited(alarmService.init());

    if (Get.isRegistered<AppDatabase>()) {
      Get.put<SmsInboxDataSource>(
        const MethodChannelSmsInboxDataSource(),
        permanent: true,
      );
      Get.put<SmsSyncLocalDataSource>(
        SmsSyncLocalDataSource(Get.find<AppDatabase>().smsSyncDao),
        permanent: true,
      );
      Get.put<SmsSyncRepository>(
        SmsSyncRepositoryImpl(
          smsInboxDataSource: Get.find<SmsInboxDataSource>(),
          localDataSource: Get.find<SmsSyncLocalDataSource>(),
        ),
        permanent: true,
      );
      Get.put<SyncBankBalancesFromSmsUseCase>(
        SyncBankBalancesFromSmsUseCase(Get.find<SmsSyncRepository>()),
        permanent: true,
      );
      Get.put<SmsBalanceSyncService>(
        SmsBalanceSyncService(
          syncUseCase: Get.find<SyncBankBalancesFromSmsUseCase>(),
        ),
        permanent: true,
      );
    }
  }
}
