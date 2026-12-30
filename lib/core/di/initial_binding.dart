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
    final backupService = Get.put(BackupService(), permanent: true);
    unawaited(backupService.init());
    final alarmService = Get.put(AlarmService(), permanent: true);
    unawaited(alarmService.init());
    final notificationService = Get.put(
      NotificationService(nativeAlarmService: alarmService),
      permanent: true,
    );
    unawaited(notificationService.init());

    registerDatabaseDependencies();
  }

  /// Registers or refreshes permanent services that hold references to
  /// [AppDatabase] (used on startup and right after restoring a backup).
  static void registerDatabaseDependencies() {
    if (!Get.isRegistered<AppDatabase>()) return;
    final db = Get.find<AppDatabase>();

    if (!Get.isRegistered<SmsInboxDataSource>()) {
      Get.put<SmsInboxDataSource>(
        const MethodChannelSmsInboxDataSource(),
        permanent: true,
      );
    }

    if (Get.isRegistered<SmsSyncLocalDataSource>()) {
      Get.delete<SmsSyncLocalDataSource>(force: true);
    }
    Get.put<SmsSyncLocalDataSource>(
      SmsSyncLocalDataSource(db.smsSyncDao),
      permanent: true,
    );

    if (Get.isRegistered<SmsSyncRepository>()) {
      Get.delete<SmsSyncRepository>(force: true);
    }
    Get.put<SmsSyncRepository>(
      SmsSyncRepositoryImpl(
        smsInboxDataSource: Get.find<SmsInboxDataSource>(),
        localDataSource: Get.find<SmsSyncLocalDataSource>(),
      ),
      permanent: true,
    );

    if (Get.isRegistered<SyncBankBalancesFromSmsUseCase>()) {
      Get.delete<SyncBankBalancesFromSmsUseCase>(force: true);
    }
    Get.put<SyncBankBalancesFromSmsUseCase>(
      SyncBankBalancesFromSmsUseCase(Get.find<SmsSyncRepository>()),
      permanent: true,
    );

    if (Get.isRegistered<SmsBalanceSyncService>()) {
      Get.delete<SmsBalanceSyncService>(force: true);
    }
    Get.put<SmsBalanceSyncService>(
      SmsBalanceSyncService(
        syncUseCase: Get.find<SyncBankBalancesFromSmsUseCase>(),
      ),
      permanent: true,
    );
  }
}
