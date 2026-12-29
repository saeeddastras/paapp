import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class GetAllAccountsUseCase {
  final AccountRepository _repository;

  const GetAllAccountsUseCase(this._repository);

  Future<Result<List<AccountEntity>>> call() => _repository.getAllAccounts();
}
