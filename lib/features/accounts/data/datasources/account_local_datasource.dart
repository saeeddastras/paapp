import 'package:paapp/features/accounts/data/datasources/account_dao.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';

class AccountLocalDataSource {
  final AccountDao _dao;

  const AccountLocalDataSource(this._dao);

  Future<List<Account>> getAllAccounts() => _dao.getAllAccounts();

  Future<List<Account>> getActiveAccounts() => _dao.getActiveAccounts();

  Future<Account?> getAccountById(int id) => _dao.getAccountById(id);

  Future<int> insertAccount(Account account) => _dao.insertAccount(account);

  Future<void> updateAccount(Account account) => _dao.updateAccount(account);

  Future<void> updateAccountsSortOrder(List<int> orderedAccountIds) =>
      _dao.updateAccountsSortOrder(orderedAccountIds);

  Future<bool> deleteAccountIfUnused(int accountId) =>
      _dao.deleteAccountIfUnused(accountId);

  Future<int> deleteAccountsIfUnused(List<int> accountIds) =>
      _dao.deleteAccountsIfUnused(accountIds);

  Future<List<AccountTransaction>> getAccountTransactionsSince(
    int accountId,
    int sinceEpoch,
  ) =>
      _dao.getAccountTransactionsSince(accountId, sinceEpoch);
}
