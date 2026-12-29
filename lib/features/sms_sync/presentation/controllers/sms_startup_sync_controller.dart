import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/domain/usecases/sync_bank_balances_from_sms_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class SmsStartupSyncController extends GetxController {
  final SyncBankBalancesFromSmsUseCase _syncUseCase;
  final SmsBalanceSyncService? _syncService;
  final VoidCallback? _onNavigateToDashboard;
  final Duration _completionDelay;

  SmsStartupSyncController({
    required SyncBankBalancesFromSmsUseCase syncUseCase,
    SmsBalanceSyncService? syncService,
    VoidCallback? onNavigateToDashboard,
    Duration completionDelay = const Duration(milliseconds: 350),
  })  : _syncUseCase = syncUseCase,
        _syncService = syncService,
        _onNavigateToDashboard = onNavigateToDashboard,
        _completionDelay = completionDelay;

  final Rx<SmsSyncProgressEntity> progressState =
      const SmsSyncProgressEntity.initial().obs;
  final Rxn<SmsBalanceSyncSummaryEntity> summary =
      Rxn<SmsBalanceSyncSummaryEntity>();
  final RxBool isPermissionDenied = false.obs;
  final RxBool isRunning = false.obs;
  final RxnString errorMessage = RxnString();

  bool _hasNavigated = false;

  @override
  void onReady() {
    super.onReady();
    unawaited(startSync());
  }

  String get stageLabel {
    return switch (progressState.value.stage) {
      SmsSyncStage.checkingPermission => AppStrings.smsSyncCheckingPermission,
      SmsSyncStage.countingMessages => AppStrings.smsSyncCountingMessages,
      SmsSyncStage.scanningMessages => AppStrings.smsSyncScanningMessages,
      SmsSyncStage.savingAccounts => AppStrings.smsSyncSavingAccounts,
      SmsSyncStage.completed => AppStrings.smsSyncCompleted,
      SmsSyncStage.permissionDenied => AppStrings.smsSyncPermissionDeniedTitle,
    };
  }

  Future<void> startSync({bool requestPermissionIfNeeded = true}) async {
    if (isRunning.value || _hasNavigated) return;

    isRunning.value = true;
    isPermissionDenied.value = false;
    errorMessage.value = null;

    try {
      final result = await _syncUseCase(
        requestPermissionIfNeeded: requestPermissionIfNeeded,
        onProgress: (progress) {
          progressState.value = progress;
        },
      );

      switch (result) {
        case Success(:final data):
          summary.value = data;
          if (progressState.value.stage == SmsSyncStage.permissionDenied) {
            isPermissionDenied.value = true;
            return;
          }
          if (data.hasAccountChanges) {
            _syncService?.syncRevision.value++;
          }
          _syncService?.markInitialFlowCompleted();
          progressState.value = SmsSyncProgressEntity(
            stage: SmsSyncStage.completed,
            progress: 1.0,
            scannedCount: progressState.value.scannedCount,
            totalCount: progressState.value.totalCount,
            discoveredAccountsCount:
                progressState.value.discoveredAccountsCount,
          );
          if (_completionDelay > Duration.zero) {
            await Future<void>.delayed(_completionDelay);
          }
          enterDashboard();
        case Err(:final failure):
          errorMessage.value = failure.message;
      }
    } finally {
      isRunning.value = false;
    }
  }

  void enterDashboard() {
    if (_hasNavigated) return;
    _hasNavigated = true;
    _syncService?.markInitialFlowCompleted();
    if (_onNavigateToDashboard != null) {
      _onNavigateToDashboard();
    } else {
      Get.offAllNamed(AppRoutes.dashboard);
    }
  }
}
