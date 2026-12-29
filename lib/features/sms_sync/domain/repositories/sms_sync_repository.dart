import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';

abstract interface class SmsSyncRepository {
  bool get isSupportedPlatform;

  Future<bool> hasSmsPermission();

  Future<bool> requestSmsPermission();

  Future<Result<SmsBalanceSyncSummaryEntity>> syncBankBalancesFromRecentSms({
    int batchSize = 400,
    int maxCandidateMessages = 12000,
    int maxTransactionsPerAccount =
        IranianBankSmsParser.defaultRecentTransactionLimit,
    bool forceFullScan = false,
    bool replaceExistingAccounts = false,
    bool onlyExistingAccounts = false,
    int? newAccountWindowDays,
    void Function(SmsSyncProgressEntity progress)? onProgress,
  });
}
