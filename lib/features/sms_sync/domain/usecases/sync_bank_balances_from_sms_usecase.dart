import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/domain/repositories/sms_sync_repository.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';

class SyncBankBalancesFromSmsUseCase {
  final SmsSyncRepository _repository;

  const SyncBankBalancesFromSmsUseCase(this._repository);

  Future<Result<SmsBalanceSyncSummaryEntity>> call({
    bool requestPermissionIfNeeded = false,
    int batchSize = 400,
    int maxCandidateMessages = 12000,
    int maxTransactionsPerAccount =
        IranianBankSmsParser.defaultRecentTransactionLimit,
    bool forceFullScan = false,
    bool replaceExistingAccounts = false,
    bool onlyExistingAccounts = false,
    int? newAccountWindowDays,
    void Function(SmsSyncProgressEntity progress)? onProgress,
  }) async {
    if (!_repository.isSupportedPlatform) {
      onProgress?.call(
        const SmsSyncProgressEntity(
          stage: SmsSyncStage.completed,
          progress: 1.0,
        ),
      );
      return const Success(SmsBalanceSyncSummaryEntity.withoutPermission());
    }

    onProgress?.call(
      const SmsSyncProgressEntity(
        stage: SmsSyncStage.checkingPermission,
        progress: 0.05,
      ),
    );

    var hasPermission = await _repository.hasSmsPermission();
    if (!hasPermission && requestPermissionIfNeeded) {
      hasPermission = await _repository.requestSmsPermission();
    }
    if (!hasPermission) {
      onProgress?.call(
        const SmsSyncProgressEntity(
          stage: SmsSyncStage.permissionDenied,
          progress: 0.0,
        ),
      );
      return const Success(SmsBalanceSyncSummaryEntity.withoutPermission());
    }

    return _repository.syncBankBalancesFromRecentSms(
      batchSize: batchSize,
      maxCandidateMessages: maxCandidateMessages,
      maxTransactionsPerAccount: maxTransactionsPerAccount,
      forceFullScan: forceFullScan,
      replaceExistingAccounts: replaceExistingAccounts,
      onlyExistingAccounts: onlyExistingAccounts,
      newAccountWindowDays: newAccountWindowDays,
      onProgress: onProgress,
    );
  }
}
