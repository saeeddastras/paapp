import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class DeleteAccountUseCase {
  final AccountRepository _repository;

  const DeleteAccountUseCase(this._repository);

  Future<Result<void>> call(int accountId) {
    if (accountId <= 0) {
      return Future.value(
        const Err(ValidationFailure(AppStrings.accountNotFoundError)),
      );
    }
    return _repository.deleteAccount(accountId);
  }
}
