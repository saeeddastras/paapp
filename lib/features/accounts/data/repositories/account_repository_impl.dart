import 'dart:math' as math;

import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/data/datasources/account_local_datasource.dart';
import 'package:paapp/features/accounts/data/mappers/account_mapper.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_transaction_activity_entity.dart';
import 'package:paapp/features/accounts/domain/entities/bulk_delete_accounts_result.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_inbox_datasource.dart';
import 'package:paapp/features/sms_sync/data/datasources/sms_sync_local_datasource.dart';
import 'package:paapp/features/sms_sync/data/mappers/discovered_bank_sender_mapper.dart';
import 'package:paapp/features/sms_sync/domain/entities/discovered_bank_sender_entity.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';

class AccountRepositoryImpl implements AccountRepository {
  static const int _maxMonthlyReportSmsCandidates = 3000;
  static const int _monthlyReportBatchSize = 400;

  final AccountLocalDataSource _localDataSource;
  final SmsInboxDataSource? _smsInboxDataSource;
  final SmsSyncLocalDataSource? _smsSyncLocalDataSource;
  final IranianBankSmsParser _parser;

  const AccountRepositoryImpl(
    this._localDataSource, {
    SmsInboxDataSource? smsInboxDataSource,
    SmsSyncLocalDataSource? smsSyncLocalDataSource,
    IranianBankSmsParser parser = const IranianBankSmsParser(),
  })  : _smsInboxDataSource = smsInboxDataSource,
        _smsSyncLocalDataSource = smsSyncLocalDataSource,
        _parser = parser;

  @override
  Future<Result<List<AccountEntity>>> getAllAccounts() async {
    try {
      final rows = await _localDataSource.getAllAccounts();
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<AccountEntity>>> getActiveAccounts() async {
    try {
      final rows = await _localDataSource.getActiveAccounts();
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<AccountEntity?>> getAccountById(int id) async {
    try {
      final row = await _localDataSource.getAccountById(id);
      return Success(row?.toEntity());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> createAccount(AccountEntity account) async {
    try {
      final id = await _localDataSource.insertAccount(account.toModel());
      return Success(id);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateAccount(AccountEntity account) async {
    try {
      final existing = account.id == null
          ? null
          : await _localDataSource.getAccountById(account.id!);
      if (existing == null) {
        return const Err(ValidationFailure(AppStrings.accountNotFoundError));
      }
      await _localDataSource.updateAccount(account.toModel());
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateAccountsOrder(List<int> orderedAccountIds) async {
    try {
      if (orderedAccountIds.isEmpty) {
        return const Success(null);
      }
      await _localDataSource.updateAccountsSortOrder(orderedAccountIds);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteAccount(int accountId) async {
    try {
      final existing = await _localDataSource.getAccountById(accountId);
      if (existing == null) {
        return const Err(ValidationFailure(AppStrings.accountNotFoundError));
      }
      final deleted = await _localDataSource.deleteAccountIfUnused(accountId);
      if (!deleted) {
        return const Err(
          ValidationFailure(AppStrings.accountDeleteHasTransactionsError),
        );
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<BulkDeleteAccountsResult>> deleteAccounts(
    List<int> accountIds,
  ) async {
    try {
      final uniqueIds = accountIds.where((id) => id > 0).toSet().toList();
      if (uniqueIds.isEmpty) {
        return const Success(
          BulkDeleteAccountsResult(
            deletedCount: 0,
            skippedWithTransactionsCount: 0,
          ),
        );
      }
      final deletedCount =
          await _localDataSource.deleteAccountsIfUnused(uniqueIds);
      return Success(
        BulkDeleteAccountsResult(
          deletedCount: deletedCount,
          skippedWithTransactionsCount: uniqueIds.length - deletedCount,
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<AccountMonthlyReportEntity>> getAccountMonthlyReport(
    int accountId, {
    int days = 30,
  }) async {
    try {
      final accountRow = await _localDataSource.getAccountById(accountId);
      if (accountRow == null) {
        return const Err(ValidationFailure(AppStrings.accountNotFoundError));
      }
      final account = accountRow.toEntity();
      final sinceEpoch = DateTime.now()
          .subtract(Duration(days: days))
          .millisecondsSinceEpoch;

      final activities = <AccountTransactionActivityEntity>[];

      final localTxs = await _localDataSource.getAccountTransactionsSince(
        accountId,
        sinceEpoch,
      );
      for (final tx in localTxs) {
        final isDeposit = _isLocalTransactionDeposit(tx, accountId);
        activities.add(
          AccountTransactionActivityEntity(
            id: 'tx_${tx.id ?? tx.dateEpoch}',
            direction: isDeposit
                ? AccountTransactionDirection.deposit
                : AccountTransactionDirection.withdrawal,
            amountToman: tx.amount,
            title: _localTransactionTitle(tx, isDeposit),
            note: tx.note,
            occurredAtEpoch: tx.dateEpoch,
            source: AccountActivitySource.localTransaction,
          ),
        );
      }

      var hasSmsPermission = false;
      final smsSource = _smsInboxDataSource;
      if (smsSource != null && smsSource.isSupported) {
        hasSmsPermission = await smsSource.hasPermission();
        if (hasSmsPermission) {
          final knownSendersMap = <String, DiscoveredBankSenderEntity>{};
          if (_smsSyncLocalDataSource != null) {
            final storedSenders =
                await _smsSyncLocalDataSource.getAllDiscoveredSenders();
            for (final sender in storedSenders) {
              knownSendersMap[sender.senderAddress] = sender.toEntity();
            }
          }

          final totalCandidates = await smsSource.countCandidateInboxMessages(
            sinceEpoch: sinceEpoch,
          );
          final effectiveTotal =
              math.min(totalCandidates, _maxMonthlyReportSmsCandidates);

          var offset = 0;
          while (offset < effectiveTotal) {
            final remaining = effectiveTotal - offset;
            final limit = math.min(_monthlyReportBatchSize, remaining);
            final batch = await smsSource.readCandidateInboxBatch(
              sinceEpoch: sinceEpoch,
              offset: offset,
              limit: limit,
            );
            for (final sms in batch.messages) {
              final txActivity = _parser.parseTransactionActivity(
                sms,
                knownSenders: knownSendersMap,
              );
              if (txActivity == null) continue;
              if (!_parser.matchesAccountCriteria(
                parsed: txActivity.parsedSms,
                accountBankKey: account.bankKey,
                accountIdentifier: account.accountIdentifier,
                accountCardNumber: account.cardNumber,
                accountName: account.name,
              )) {
                continue;
              }
              activities.add(
                AccountTransactionActivityEntity(
                  id: 'sms_${sms.id}_${sms.receivedAtEpoch}',
                  direction: txActivity.isDeposit
                      ? AccountTransactionDirection.deposit
                      : AccountTransactionDirection.withdrawal,
                  amountToman: txActivity.amountToman,
                  balanceAfterToman: txActivity.parsedSms.balanceToman,
                  title: txActivity.title,
                  occurredAtEpoch: sms.receivedAtEpoch,
                  source: AccountActivitySource.sms,
                ),
              );
            }
            if (!batch.hasMore || batch.nextOffset <= offset) {
              break;
            }
            offset = batch.nextOffset;
          }
        }
      }

      activities.sort(
        (a, b) => b.occurredAtEpoch.compareTo(a.occurredAtEpoch),
      );

      var totalDepositsToman = 0;
      var totalWithdrawalsToman = 0;
      var depositCount = 0;
      var withdrawalCount = 0;

      for (final item in activities) {
        if (item.isDeposit) {
          totalDepositsToman += item.amountToman;
          depositCount++;
        } else {
          totalWithdrawalsToman += item.amountToman;
          withdrawalCount++;
        }
      }

      return Success(
        AccountMonthlyReportEntity(
          account: account,
          totalDepositsToman: totalDepositsToman,
          totalWithdrawalsToman: totalWithdrawalsToman,
          depositCount: depositCount,
          withdrawalCount: withdrawalCount,
          transactions: activities,
          hasSmsPermission: hasSmsPermission,
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  bool _isLocalTransactionDeposit(AccountTransaction tx, int accountId) {
    if (tx.type == 'TRANSFER') {
      return tx.toAccountId == accountId;
    }
    return tx.type == 'INCOME' ||
        tx.type == 'PERSON_SETTLEMENT_IN' ||
        tx.type == 'LOAN_RECEIVED' ||
        tx.type == 'CHEQUE_PASS_IN';
  }

  String _localTransactionTitle(AccountTransaction tx, bool isDeposit) {
    return switch (tx.type) {
      'INCOME' => 'درآمد',
      'EXPENSE' => 'هزینه',
      'TRANSFER' => isDeposit ? 'انتقال ورودی' : 'انتقال خروجی',
      'INSTALLMENT_PAYMENT' => 'پرداخت قسط',
      'PERSON_SETTLEMENT_IN' => 'دریافت از شخص',
      'PERSON_SETTLEMENT_OUT' => 'پرداخت به شخص',
      'LOAN_RECEIVED' => 'واریز وام / تسهیلات',
      'CHEQUE_PASS_IN' => 'وصول چک دریافتی',
      'CHEQUE_PASS_OUT' => 'پاس شدن چک صادره',
      'ADJUSTMENT' => 'اصلاح موجودی',
      _ => isDeposit ? 'واریز به حساب' : 'برداشت از حساب',
    };
  }
}
