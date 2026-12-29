import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/domain/entities/bulk_delete_accounts_result.dart';

abstract interface class AccountRepository {
  Future<Result<List<AccountEntity>>> getAllAccounts();
  Future<Result<List<AccountEntity>>> getActiveAccounts();
  Future<Result<AccountEntity?>> getAccountById(int id);
  Future<Result<int>> createAccount(AccountEntity account);
  Future<Result<void>> updateAccount(AccountEntity account);
  Future<Result<void>> updateAccountsOrder(List<int> orderedAccountIds);
  Future<Result<void>> deleteAccount(int accountId);
  Future<Result<BulkDeleteAccountsResult>> deleteAccounts(List<int> accountIds);
  Future<Result<AccountMonthlyReportEntity>> getAccountMonthlyReport(
    int accountId, {
    int days = 30,
  });
}
