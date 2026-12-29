import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class GetActiveAccountsUseCase {
  final AccountRepository _repository;

  const GetActiveAccountsUseCase(this._repository);

  Future<Result<List<AccountEntity>>> call() {
    return _repository.getActiveAccounts();
  }
}
