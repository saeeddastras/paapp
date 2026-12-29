import 'package:paapp/features/sms_sync/data/datasources/sms_sync_dao.dart';
import 'package:paapp/features/sms_sync/data/models/discovered_bank_sender.dart';
import 'package:paapp/features/sms_sync/data/models/sms_sync_state.dart';

class SmsSyncLocalDataSource {
  final SmsSyncDao _dao;

  const SmsSyncLocalDataSource(this._dao);

  Future<SmsSyncState?> getSmsSyncState() => _dao.getSmsSyncState();

  Future<List<DiscoveredBankSender>> getAllDiscoveredSenders() =>
      _dao.getAllDiscoveredSenders();

  Future<SmsSyncDbApplyResult> applyDiscoveredBalancesAtomic({
    required List<DiscoveredBankSender> discoveredSenders,
    required List<SmsAccountBalanceSnapshot> accountSnapshots,
    required int maxScannedSmsEpoch,
    required int syncCompletedAt,
    bool replaceExistingAccounts = false,
    bool onlyExistingAccounts = false,
    int? newAccountSinceEpoch,
  }) {
    if (replaceExistingAccounts) {
      return _dao.resetAndApplyDiscoveredBalancesAtomic(
        discoveredSenders,
        accountSnapshots,
        maxScannedSmsEpoch,
        syncCompletedAt,
      );
    }
    if (onlyExistingAccounts) {
      return _dao.applyBalancesForExistingAccountsAtomic(
        discoveredSenders,
        accountSnapshots,
        maxScannedSmsEpoch,
        syncCompletedAt,
      );
    }
    if (newAccountSinceEpoch != null && newAccountSinceEpoch > 0) {
      return _dao.applyDiscoveredBalancesInWindowAtomic(
        discoveredSenders,
        accountSnapshots,
        maxScannedSmsEpoch,
        syncCompletedAt,
        newAccountSinceEpoch,
      );
    }
    return _dao.applyDiscoveredBalancesAtomic(
      discoveredSenders,
      accountSnapshots,
      maxScannedSmsEpoch,
      syncCompletedAt,
    );
  }
}
