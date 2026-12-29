import 'package:floor/floor.dart';
import 'package:paapp/features/accounts/data/models/account.dart';
import 'package:paapp/features/accounts/data/models/account_transaction.dart';
import 'package:paapp/features/accounts/data/models/category.dart';

@dao
abstract class AccountDao {
  @Query('SELECT * FROM accounts ORDER BY is_archived ASC, id DESC')
  Future<List<Account>> getAllAccounts();

  @Query('SELECT * FROM accounts WHERE is_archived = 0 ORDER BY id DESC')
  Future<List<Account>> getActiveAccounts();

  @Query('SELECT * FROM accounts WHERE id = :id')
  Future<Account?> getAccountById(int id);

  @insert
  Future<int> insertAccount(Account account);

  @update
  Future<void> updateAccount(Account account);

  @Query('UPDATE accounts SET sort_order = :sortOrder WHERE id = :accountId')
  Future<void> updateAccountSortOrder(int accountId, int sortOrder);

  @transaction
  Future<void> updateAccountsSortOrder(List<int> orderedAccountIds) async {
    for (var i = 0; i < orderedAccountIds.length; i++) {
      await updateAccountSortOrder(orderedAccountIds[i], i + 1);
    }
  }

  @Query('DELETE FROM accounts WHERE id = :id')
  Future<void> deleteAccountById(int id);

  @Query(
    'SELECT COUNT(*) FROM transactions WHERE account_id = :accountId OR to_account_id = :accountId',
  )
  Future<int?> countTransactionsForAccount(int accountId);

  @Query(
    'SELECT * FROM transactions WHERE (account_id = :accountId OR to_account_id = :accountId) AND date_epoch >= :sinceEpoch ORDER BY date_epoch DESC, id DESC',
  )
  Future<List<AccountTransaction>> getAccountTransactionsSince(
    int accountId,
    int sinceEpoch,
  );

  @transaction
  Future<bool> deleteAccountIfUnused(int accountId) async {
    final txCount = await countTransactionsForAccount(accountId) ?? 0;
    if (txCount > 0) return false;
    await deleteAccountById(accountId);
    return true;
  }

  @transaction
  Future<int> deleteAccountsIfUnused(List<int> accountIds) async {
    var deletedCount = 0;
    for (final accountId in accountIds) {
      final deleted = await deleteAccountIfUnused(accountId);
      if (deleted) {
        deletedCount++;
      }
    }
    return deletedCount;
  }

  @Query('SELECT * FROM categories ORDER BY type ASC, id ASC')
  Future<List<Category>> getAllCategories();

  @insert
  Future<int> insertCategory(Category category);

  @Query('SELECT * FROM transactions ORDER BY date_epoch DESC, id DESC')
  Future<List<AccountTransaction>> getAllTransactions();

  @insert
  Future<int> insertTransaction(AccountTransaction transaction);
}
