import 'dart:math' as math;

import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_dao.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/data/mappers/discovered_bank_sender_mapper.dart';
import 'package:paapp/features/sms_sync/domain/entities/discovered_bank_sender_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_balance_sync_summary_entity.dart';
import 'package:paapp/features/sms_sync/domain/entities/sms_sync_progress_entity.dart';
import 'package:paapp/features/sms_sync/domain/repositories/sms_sync_repository.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';

class SmsSyncRepositoryImpl implements SmsSyncRepository {
  final SmsInboxDataSource _smsInboxDataSource;
  final SmsSyncLocalDataSource _localDataSource;
  final IranianBankSmsParser _parser;

  const SmsSyncRepositoryImpl({
    required SmsInboxDataSource smsInboxDataSource,
    required SmsSyncLocalDataSource localDataSource,
    IranianBankSmsParser parser = const IranianBankSmsParser(),
  })  : _smsInboxDataSource = smsInboxDataSource,
        _localDataSource = localDataSource,
        _parser = parser;

  @override
  bool get isSupportedPlatform => _smsInboxDataSource.isSupported;

  @override
  Future<bool> hasSmsPermission() => _smsInboxDataSource.hasPermission();

  @override
  Future<bool> requestSmsPermission() => _smsInboxDataSource.requestPermission();

  @override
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
  }) async {
    try {
      onProgress?.call(
        const SmsSyncProgressEntity(
          stage: SmsSyncStage.countingMessages,
          progress: 0.10,
        ),
      );

      final isFullRescan = forceFullScan || replaceExistingAccounts;
      final syncState = isFullRescan
          ? null
          : await _localDataSource.getSmsSyncState();
      final sinceEpoch = syncState?.lastScannedSmsEpoch ?? 0;

      final totalCandidates =
          await _smsInboxDataSource.countCandidateInboxMessages(
        sinceEpoch: sinceEpoch,
      );
      if (totalCandidates <= 0) {
        if (replaceExistingAccounts) {
          await _localDataSource.applyDiscoveredBalancesAtomic(
            discoveredSenders: const [],
            accountSnapshots: const [],
            maxScannedSmsEpoch: 0,
            syncCompletedAt: DateTime.now().millisecondsSinceEpoch,
            replaceExistingAccounts: true,
          );
        }
        onProgress?.call(
          const SmsSyncProgressEntity(
            stage: SmsSyncStage.completed,
            progress: 1.0,
          ),
        );
        return const Success(SmsBalanceSyncSummaryEntity(hasPermission: true));
      }

      final effectiveTotal = math.min(totalCandidates, maxCandidateMessages);
      final knownSendersMap = <String, DiscoveredBankSenderEntity>{};
      if (!replaceExistingAccounts) {
        final storedSenders = await _localDataSource.getAllDiscoveredSenders();
        for (final sender in storedSenders) {
          knownSendersMap[sender.senderAddress] = sender.toEntity();
        }
      }

      final observations = <SmsBalanceObservation>[];
      final discoveredGroups = <String>{};
      final txCountByAccount = <String, int>{};
      final discoveredSendersByAddress = <String, DiscoveredBankSenderEntity>{};

      var offset = 0;
      var scannedSmsCount = 0;
      var matchedBankSmsCount = 0;
      var maxSmsEpochSeen = sinceEpoch;

      while (offset < effectiveTotal) {
        final remainingBudget = effectiveTotal - offset;
        final currentLimit = math.min(batchSize, remainingBudget);

        final batch = await _smsInboxDataSource.readCandidateInboxBatch(
          sinceEpoch: sinceEpoch,
          offset: offset,
          limit: currentLimit,
        );

        final sortedBatch = List.of(batch.messages)
          ..sort((a, b) => b.receivedAtEpoch.compareTo(a.receivedAtEpoch));

        for (final sms in sortedBatch) {
          scannedSmsCount++;
          if (sms.receivedAtEpoch > maxSmsEpochSeen) {
            maxSmsEpochSeen = sms.receivedAtEpoch;
          }

          final parsed = _parser.parseMessage(
            sms,
            knownSenders: knownSendersMap,
          );
          if (parsed == null) continue;

          final groupKey = parsed.accountGroupKey;
          final seenCount = txCountByAccount[groupKey] ?? 0;
          if (seenCount >= maxTransactionsPerAccount) {
            continue;
          }
          txCountByAccount[groupKey] = seenCount + 1;
          matchedBankSmsCount++;
          discoveredGroups.add(groupKey);

          final txActivity = _parser.parseTransactionActivity(
            sms,
            knownSenders: knownSendersMap,
          );
          final txDelta = txActivity == null
              ? null
              : (txActivity.isDeposit
                    ? txActivity.amountToman
                    : -txActivity.amountToman);

          observations.add(
            SmsBalanceObservation(
              parsedSms: parsed,
              txDeltaToman: txDelta,
            ),
          );

          final senderEntity = DiscoveredBankSenderEntity(
            senderAddress: parsed.normalizedSender,
            bankKey: parsed.bankKey,
            bankDisplayName: parsed.bankDisplayName,
            lastSeenEpoch: parsed.receivedAtEpoch,
          );
          final existingSender =
              discoveredSendersByAddress[parsed.normalizedSender];
          if (existingSender == null ||
              senderEntity.lastSeenEpoch > existingSender.lastSeenEpoch) {
            discoveredSendersByAddress[parsed.normalizedSender] = senderEntity;
            knownSendersMap[parsed.normalizedSender] = senderEntity;
          }
        }

        final nextOffset = batch.nextOffset;
        final progressDenominator = effectiveTotal > 0 ? effectiveTotal : 1;
        final processedForProgress = math.min(
          effectiveTotal,
          math.max(nextOffset, scannedSmsCount),
        );
        final ratio = 0.15 + (0.75 * (processedForProgress / progressDenominator));

        onProgress?.call(
          SmsSyncProgressEntity(
            stage: SmsSyncStage.scanningMessages,
            progress: ratio.clamp(0.15, 0.90),
            scannedCount: processedForProgress,
            totalCount: effectiveTotal,
            discoveredAccountsCount: discoveredGroups.length,
          ),
        );

        await Future<void>.delayed(const Duration(milliseconds: 16));

        if (!batch.hasMore || nextOffset <= offset) {
          break;
        }
        offset = nextOffset;
      }

      final consolidatedSnapshots =
          IranianBankSmsParser.consolidateAccountObservations(observations);

      onProgress?.call(
        SmsSyncProgressEntity(
          stage: SmsSyncStage.savingAccounts,
          progress: 0.94,
          scannedCount: effectiveTotal,
          totalCount: effectiveTotal,
          discoveredAccountsCount: consolidatedSnapshots.length,
        ),
      );

      final syncCompletedAt = DateTime.now().millisecondsSinceEpoch;
      final newAccountSinceEpoch = !replaceExistingAccounts &&
              newAccountWindowDays != null &&
              newAccountWindowDays > 0
          ? syncCompletedAt - (newAccountWindowDays * 24 * 60 * 60 * 1000)
          : null;

      final dbResult = await _localDataSource.applyDiscoveredBalancesAtomic(
        discoveredSenders:
            discoveredSendersByAddress.values.map((e) => e.toModel()).toList(),
        accountSnapshots: consolidatedSnapshots
            .map(
              (item) => SmsAccountBalanceSnapshot(
                bankKey: item.bankKey,
                bankDisplayName: item.bankDisplayName,
                accountIdentifier: item.accountIdentifier,
                cardLast4: item.cardLast4,
                balanceToman: item.balanceToman,
                colorHex: item.colorHex,
                receivedAtEpoch: item.receivedAtEpoch,
              ),
            )
            .toList(),
        maxScannedSmsEpoch: maxSmsEpochSeen,
        syncCompletedAt: syncCompletedAt,
        replaceExistingAccounts: replaceExistingAccounts,
        onlyExistingAccounts: onlyExistingAccounts,
        newAccountSinceEpoch: newAccountSinceEpoch,
      );

      onProgress?.call(
        SmsSyncProgressEntity(
          stage: SmsSyncStage.completed,
          progress: 1.0,
          scannedCount: effectiveTotal,
          totalCount: effectiveTotal,
          discoveredAccountsCount: consolidatedSnapshots.length,
        ),
      );

      return Success(
        SmsBalanceSyncSummaryEntity(
          scannedSmsCount: scannedSmsCount,
          matchedBankSmsCount: matchedBankSmsCount,
          discoveredSenderCount: dbResult.newlyDiscoveredSendersCount,
          createdAccountsCount: dbResult.createdAccountsCount,
          updatedAccountsCount: dbResult.updatedAccountsCount,
          hasPermission: true,
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }
}
