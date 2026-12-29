import 'dart:async';

import 'package:get/get.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/domain/usecases/sync_bank_balances_from_sms_usecase.dart';

class SmsBalanceSyncService extends GetxService {
  static const Duration _resumeCooldown = Duration(seconds: 5);
  static const int defaultUpdateNewAccountWindowDays = 7;

  final SyncBankBalancesFromSmsUseCase _syncUseCase;

  SmsBalanceSyncService({
    required SyncBankBalancesFromSmsUseCase syncUseCase,
  }) : _syncUseCase = syncUseCase;

  final RxInt syncRevision = 0.obs;
  final RxBool isSyncing = false.obs;
  final Rxn<SmsBalanceSyncSummaryEntity> lastSummary =
      Rxn<SmsBalanceSyncSummaryEntity>();

  DateTime? _lastCompletedAt;

  void markInitialFlowCompleted() {
    // Kept for backward compatibility with startup sync controller.
  }

  Future<SmsBalanceSyncSummaryEntity?> syncWithProgress({
    bool requestPermissionIfNeeded = true,
    bool forceFullScan = false,
    bool replaceExistingAccounts = false,
    bool onlyExistingAccounts = false,
    int? newAccountWindowDays,
    void Function(SmsSyncProgressEntity progress)? onProgress,
  }) async {
    if (isSyncing.value) return lastSummary.value;

    isSyncing.value = true;
    try {
      final result = await _syncUseCase(
        requestPermissionIfNeeded: requestPermissionIfNeeded,
        forceFullScan: forceFullScan,
        replaceExistingAccounts: replaceExistingAccounts,
        onlyExistingAccounts: onlyExistingAccounts,
        newAccountWindowDays: newAccountWindowDays,
        onProgress: onProgress,
      );
      _lastCompletedAt = DateTime.now();

      switch (result) {
        case Success(:final data):
          lastSummary.value = data;
          if (data.hasAccountChanges || replaceExistingAccounts) {
            syncRevision.value++;
          }
          return data;
        case Err():
          return null;
      }
    } finally {
      isSyncing.value = false;
    }
  }

  /// Updates existing kept accounts without deleting them and only adds
  /// outside accounts that had a transaction within the last 7 days.
  Future<SmsBalanceSyncSummaryEntity?> updateAccountsFromSms({
    void Function(SmsSyncProgressEntity progress)? onProgress,
  }) {
    return syncWithProgress(
      requestPermissionIfNeeded: true,
      forceFullScan: true,
      replaceExistingAccounts: false,
      onlyExistingAccounts: false,
      newAccountWindowDays: defaultUpdateNewAccountWindowDays,
      onProgress: onProgress,
    );
  }

  /// Scans SMS inbox and updates ONLY existing registered accounts without
  /// creating any new unsolicited accounts.
  Future<SmsBalanceSyncSummaryEntity?> syncRegisteredAccountsFromSms({
    void Function(SmsSyncProgressEntity progress)? onProgress,
  }) {
    return syncWithProgress(
      requestPermissionIfNeeded: true,
      forceFullScan: true,
      replaceExistingAccounts: false,
      onlyExistingAccounts: true,
      newAccountWindowDays: null,
      onProgress: onProgress,
    );
  }

  /// Clears non-manual accounts without local transactions and rebuilds all
  /// discovered accounts from SMS from scratch.
  Future<SmsBalanceSyncSummaryEntity?> resetAndResyncFromSms({
    void Function(SmsSyncProgressEntity progress)? onProgress,
  }) {
    return syncWithProgress(
      requestPermissionIfNeeded: true,
      forceFullScan: true,
      replaceExistingAccounts: true,
      onlyExistingAccounts: false,
      newAccountWindowDays: null,
      onProgress: onProgress,
    );
  }

  void notifyAccountsChanged() {
    syncRevision.value++;
  }

  Future<SmsBalanceSyncSummaryEntity?> syncSilently({
    bool requestPermissionIfNeeded = false,
    bool force = false,
  }) async {
    if (isSyncing.value) return lastSummary.value;

    final now = DateTime.now();
    if (!force &&
        _lastCompletedAt != null &&
        now.difference(_lastCompletedAt!) < _resumeCooldown) {
      return lastSummary.value;
    }

    return syncWithProgress(
      requestPermissionIfNeeded: requestPermissionIfNeeded,
      newAccountWindowDays: defaultUpdateNewAccountWindowDays,
    );
  }
}
