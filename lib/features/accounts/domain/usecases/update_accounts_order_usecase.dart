import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class UpdateAccountsOrderUseCase {
  final AccountRepository _repository;

  const UpdateAccountsOrderUseCase(this._repository);

  Future<Result<void>> call(List<int> orderedAccountIds) {
    return _repository.updateAccountsOrder(orderedAccountIds);
  }
}
