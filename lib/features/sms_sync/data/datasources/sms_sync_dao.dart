import 'package:floor/floor.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/sms_sync/data/models/discovered_bank_sender.dart';
import 'package:paapp/features/sms_sync/data/models/sms_sync_state.dart';

class SmsAccountBalanceSnapshot {
  final String bankKey;
  final String bankDisplayName;
  final String? accountIdentifier;
  final String? cardLast4;
  final int balanceToman;
  final String colorHex;
  final int receivedAtEpoch;

  const SmsAccountBalanceSnapshot({
    required this.bankKey,
    required this.bankDisplayName,
    this.accountIdentifier,
    this.cardLast4,
    required this.balanceToman,
    required this.colorHex,
    required this.receivedAtEpoch,
  });
}

class SmsSyncDbApplyResult {
  final int createdAccountsCount;
  final int updatedAccountsCount;
  final int newlyDiscoveredSendersCount;

  const SmsSyncDbApplyResult({
    required this.createdAccountsCount,
    required this.updatedAccountsCount,
    required this.newlyDiscoveredSendersCount,
  });
}

@dao
abstract class SmsSyncDao {
  @Query('SELECT * FROM sms_sync_state WHERE id = 1 LIMIT 1')
  Future<SmsSyncState?> getSmsSyncState();

  @Insert(onConflict: OnConflictStrategy.replace)
  Future<void> upsertSmsSyncState(SmsSyncState state);

  @Query('SELECT * FROM sms_bank_sources ORDER BY last_seen_epoch DESC')
  Future<List<DiscoveredBankSender>> getAllDiscoveredSenders();

  @Query(
    'SELECT * FROM sms_bank_sources WHERE sender_address = :senderAddress LIMIT 1',
  )
  Future<DiscoveredBankSender?> findDiscoveredSenderByAddress(
    String senderAddress,
  );

  @insert
  Future<int> insertDiscoveredSender(DiscoveredBankSender sender);

  @update
  Future<void> updateDiscoveredSender(DiscoveredBankSender sender);

  @Query('SELECT * FROM accounts WHERE is_archived = 0 ORDER BY id ASC')
  Future<List<Account>> getActiveAccounts();

  @Query('DELETE FROM sms_sync_state')
  Future<void> clearSmsSyncState();

  @Query('DELETE FROM sms_bank_sources')
  Future<void> clearDiscoveredSenders();

  @Query(
    'DELETE FROM accounts WHERE is_manual = 0 AND id NOT IN (SELECT DISTINCT account_id FROM transactions) AND id NOT IN (SELECT DISTINCT to_account_id FROM transactions WHERE to_account_id IS NOT NULL)',
  )
  Future<void> deleteNonManualAccountsWithoutTransactions();

  @Query(
    'UPDATE accounts SET last_sms_sync_epoch = NULL WHERE is_manual = 0 AND last_sms_sync_epoch IS NOT NULL',
  )
  Future<void> clearNonManualAccountsSyncEpoch();

  @insert
  Future<int> insertAccount(Account account);

  @update
  Future<void> updateAccount(Account account);

  @transaction
  Future<SmsSyncDbApplyResult> applyDiscoveredBalancesAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
  ) {
    return _applyDiscoveredBalancesInternal(
      discoveredSenders,
      accountSnapshots,
      maxScannedSmsEpoch,
      syncCompletedAt,
    );
  }

  @transaction
  Future<SmsSyncDbApplyResult> applyDiscoveredBalancesInWindowAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
    int newAccountSinceEpoch,
  ) {
    return _applyDiscoveredBalancesInternal(
      discoveredSenders,
      accountSnapshots,
      maxScannedSmsEpoch,
      syncCompletedAt,
      newAccountSinceEpoch:
          newAccountSinceEpoch > 0 ? newAccountSinceEpoch : null,
    );
  }

  @transaction
  Future<SmsSyncDbApplyResult> applyBalancesForExistingAccountsAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
  ) {
    return _applyDiscoveredBalancesInternal(
      discoveredSenders,
      accountSnapshots,
      maxScannedSmsEpoch,
      syncCompletedAt,
      createMissingAccounts: false,
    );
  }

  @transaction
  Future<SmsSyncDbApplyResult> resetAndApplyDiscoveredBalancesAtomic(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt,
  ) async {
    await clearSmsSyncState();
    await clearDiscoveredSenders();
    await deleteNonManualAccountsWithoutTransactions();
    await clearNonManualAccountsSyncEpoch();
    return _applyDiscoveredBalancesInternal(
      discoveredSenders,
      accountSnapshots,
      maxScannedSmsEpoch,
      syncCompletedAt,
    );
  }

  Future<SmsSyncDbApplyResult> _applyDiscoveredBalancesInternal(
    List<DiscoveredBankSender> discoveredSenders,
    List<SmsAccountBalanceSnapshot> accountSnapshots,
    int maxScannedSmsEpoch,
    int syncCompletedAt, {
    int? newAccountSinceEpoch,
    bool createMissingAccounts = true,
  }) async {
    var newlyDiscoveredSendersCount = 0;

    for (final sender in discoveredSenders) {
      final existing = await findDiscoveredSenderByAddress(sender.senderAddress);
      if (existing == null) {
        await insertDiscoveredSender(sender);
        newlyDiscoveredSendersCount++;
      } else if (sender.lastSeenEpoch > existing.lastSeenEpoch ||
          existing.bankKey != sender.bankKey ||
          existing.bankDisplayName != sender.bankDisplayName) {
        await updateDiscoveredSender(
          DiscoveredBankSender(
            id: existing.id,
            senderAddress: existing.senderAddress,
            bankKey: sender.bankKey,
            bankDisplayName: sender.bankDisplayName,
            lastSeenEpoch: sender.lastSeenEpoch > existing.lastSeenEpoch
                ? sender.lastSeenEpoch
                : existing.lastSeenEpoch,
          ),
        );
      }
    }

    final activeAccounts = List<Account>.from(await getActiveAccounts());
    var createdAccountsCount = 0;
    var updatedAccountsCount = 0;

    for (final snapshot in accountSnapshots) {
      final matchedIndex = _findMatchingAccountIndex(activeAccounts, snapshot);
      if (matchedIndex >= 0) {
        final matched = activeAccounts[matchedIndex];
        final previousSyncEpoch = matched.lastSmsSyncEpoch ?? 0;
        if (snapshot.receivedAtEpoch <= previousSyncEpoch) {
          continue;
        }

        final updated = Account(
          id: matched.id,
          name: matched.name,
          cardNumber: matched.cardNumber ??
              (snapshot.cardLast4 != null ? '****${snapshot.cardLast4}' : null),
          initialBalance: matched.initialBalance,
          currentBalance: snapshot.balanceToman,
          colorHex: matched.colorHex,
          includeInTotal: matched.includeInTotal,
          isArchived: matched.isArchived,
          isManual: matched.isManual,
          syncFromSms: matched.syncFromSms,
          sortOrder: matched.sortOrder,
          bankKey: matched.bankKey ?? snapshot.bankKey,
          accountIdentifier:
              matched.accountIdentifier ?? snapshot.accountIdentifier,
          lastSmsSyncEpoch: snapshot.receivedAtEpoch,
        );
        await updateAccount(updated);
        activeAccounts[matchedIndex] = updated;
        updatedAccountsCount++;
      } else {
        if (!createMissingAccounts) {
          continue;
        }
        if (newAccountSinceEpoch != null &&
            snapshot.receivedAtEpoch < newAccountSinceEpoch) {
          continue;
        }
        final suffix = snapshot.cardLast4 ?? snapshot.accountIdentifier;
        final accountName = suffix != null
            ? '${snapshot.bankDisplayName} (${CurrencyFormatter.toPersianDigits(suffix)})'
            : snapshot.bankDisplayName;

        final newAccount = Account(
          name: accountName,
          cardNumber:
              snapshot.cardLast4 != null ? '****${snapshot.cardLast4}' : null,
          initialBalance: snapshot.balanceToman,
          currentBalance: snapshot.balanceToman,
          colorHex: snapshot.colorHex,
          includeInTotal: true,
          isArchived: false,
          isManual: false,
          syncFromSms: true,
          bankKey: snapshot.bankKey,
          accountIdentifier: snapshot.accountIdentifier,
          lastSmsSyncEpoch: snapshot.receivedAtEpoch,
        );
        final newId = await insertAccount(newAccount);
        activeAccounts.add(
          Account(
            id: newId,
            name: newAccount.name,
            cardNumber: newAccount.cardNumber,
            initialBalance: newAccount.initialBalance,
            currentBalance: newAccount.currentBalance,
            colorHex: newAccount.colorHex,
            includeInTotal: newAccount.includeInTotal,
            isArchived: newAccount.isArchived,
            isManual: newAccount.isManual,
            syncFromSms: newAccount.syncFromSms,
            bankKey: newAccount.bankKey,
            accountIdentifier: newAccount.accountIdentifier,
            lastSmsSyncEpoch: newAccount.lastSmsSyncEpoch,
          ),
        );
        createdAccountsCount++;
      }
    }

    if (maxScannedSmsEpoch > 0) {
      final previousState = await getSmsSyncState();
      final nextWatermark =
          previousState != null &&
                  previousState.lastScannedSmsEpoch > maxScannedSmsEpoch
              ? previousState.lastScannedSmsEpoch
              : maxScannedSmsEpoch;
      await upsertSmsSyncState(
        SmsSyncState(
          id: 1,
          lastScannedSmsEpoch: nextWatermark,
          lastSyncCompletedAt: syncCompletedAt,
        ),
      );
    }

    return SmsSyncDbApplyResult(
      createdAccountsCount: createdAccountsCount,
      updatedAccountsCount: updatedAccountsCount,
      newlyDiscoveredSendersCount: newlyDiscoveredSendersCount,
    );
  }

  int _findMatchingAccountIndex(
    List<Account> accounts,
    SmsAccountBalanceSnapshot snapshot,
  ) {
    if (snapshot.accountIdentifier != null) {
      for (var i = 0; i < accounts.length; i++) {
        final account = accounts[i];
        if (!account.syncFromSms) continue;
        if (_bankKeysCompatible(account.bankKey, snapshot.bankKey) &&
            account.accountIdentifier == snapshot.accountIdentifier) {
          return i;
        }
      }
      for (var i = 0; i < accounts.length; i++) {
        final account = accounts[i];
        if (!account.syncFromSms) continue;
        if (account.bankKey == null &&
            account.accountIdentifier == snapshot.accountIdentifier) {
          return i;
        }
      }
    }

    if (snapshot.cardLast4 != null) {
      for (var i = 0; i < accounts.length; i++) {
        final account = accounts[i];
        if (!account.syncFromSms) continue;
        if (account.bankKey != null &&
            !_bankKeysCompatible(account.bankKey, snapshot.bankKey)) {
          continue;
        }
        final cardDigits = _digitsOnly(account.cardNumber ?? '');
        if (cardDigits.length >= 4 &&
            cardDigits.endsWith(snapshot.cardLast4!)) {
          return i;
        }
      }
    }

    if (snapshot.accountIdentifier == null) {
      for (var i = 0; i < accounts.length; i++) {
        final account = accounts[i];
        if (!account.syncFromSms) continue;
        if (_bankKeysCompatible(account.bankKey, snapshot.bankKey) &&
            account.accountIdentifier == null) {
          return i;
        }
      }
    } else {
      // If there is a single legacy unidentified account for this bank and
      // no identified account exists yet, upgrade it instead of duplicating.
      final unidentifiedIndices = <int>[];
      var hasIdentifiedSameBank = false;
      for (var i = 0; i < accounts.length; i++) {
        final account = accounts[i];
        if (!account.syncFromSms) continue;
        if (!_bankKeysCompatible(account.bankKey, snapshot.bankKey)) continue;
        if (account.accountIdentifier == null) {
          final cardDigits = _digitsOnly(account.cardNumber ?? '');
          final hasConflictingCard = cardDigits.length >= 4 &&
              snapshot.cardLast4 != null &&
              !cardDigits.endsWith(snapshot.cardLast4!);
          if (!hasConflictingCard) {
            unidentifiedIndices.add(i);
          }
        } else {
          hasIdentifiedSameBank = true;
        }
      }
      if (!hasIdentifiedSameBank && unidentifiedIndices.length == 1) {
        return unidentifiedIndices.single;
      }
    }

    final normalizedBankName = _normalizeBankTitle(snapshot.bankDisplayName);
    if (normalizedBankName.isNotEmpty) {
      for (var i = 0; i < accounts.length; i++) {
        final account = accounts[i];
        if (!account.syncFromSms) continue;
        if (account.bankKey != null || account.accountIdentifier != null) {
          continue;
        }
        final cardDigits = _digitsOnly(account.cardNumber ?? '');
        if (snapshot.cardLast4 != null &&
            cardDigits.length >= 4 &&
            !cardDigits.endsWith(snapshot.cardLast4!)) {
          continue;
        }
        final normalizedAccountName = _normalizeBankTitle(account.name);
        if (normalizedAccountName.contains(normalizedBankName)) {
          return i;
        }
      }
    }

    return -1;
  }

  bool _bankKeysCompatible(String? accountBankKey, String snapshotBankKey) {
    if (accountBankKey == null) return false;
    if (accountBankKey == snapshotBankKey) return true;
    return (accountBankKey == 'AYANDEH' && snapshotBankKey == 'MELLI') ||
        (accountBankKey == 'MELLI' && snapshotBankKey == 'AYANDEH');
  }

  String _digitsOnly(String input) =>
      CurrencyFormatter.toEnglishDigits(input).replaceAll(RegExp(r'[^0-9]'), '');

  String _normalizeBankTitle(String title) {
    return CurrencyFormatter.toEnglishDigits(title)
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('بانک', '')
        .replaceAll('موسسه اعتباری', '')
        .replaceAll('موسسه', '')
        .replaceAll('قرض الحسنه', '')
        .replaceAll('قرض‌الحسنه', '')
        .replaceAll(RegExp(r'\s+'), '')
        .toLowerCase();
  }
}
