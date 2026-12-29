import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class UpdateAccountUseCase {
  final AccountRepository _repository;

  const UpdateAccountUseCase(this._repository);

  Future<Result<void>> call(AccountEntity account) {
    if (account.id == null || account.id! <= 0) {
      return Future.value(
        const Err(ValidationFailure(AppStrings.accountNotFoundError)),
      );
    }
    if (account.name.trim().isEmpty) {
      return Future.value(
        const Err(ValidationFailure(AppStrings.requiredFieldError)),
      );
    }
    if (account.currentBalance < 0) {
      return Future.value(
        const Err(ValidationFailure(AppStrings.invalidAmountError)),
      );
    }
    return _repository.updateAccount(account);
  }
}
