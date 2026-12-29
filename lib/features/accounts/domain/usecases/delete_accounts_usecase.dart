import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/bulk_delete_accounts_result.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class DeleteAccountsUseCase {
  final AccountRepository _repository;

  const DeleteAccountsUseCase(this._repository);

  Future<Result<BulkDeleteAccountsResult>> call(List<int> accountIds) {
    final uniqueIds = accountIds.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) {
      return Future.value(
        const Success(
          BulkDeleteAccountsResult(
            deletedCount: 0,
            skippedWithTransactionsCount: 0,
          ),
        ),
      );
    }
    return _repository.deleteAccounts(uniqueIds);
  }
}
