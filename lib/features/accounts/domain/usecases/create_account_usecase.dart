import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class CreateAccountUseCase {
  final AccountRepository _repository;

  const CreateAccountUseCase(this._repository);

  Future<Result<int>> call(AccountEntity account) {
    if (account.name.trim().isEmpty) {
      return Future.value(const Err(ValidationFailure('نام حساب الزامی است')));
    }
    if (account.initialBalance < 0 || account.currentBalance < 0) {
      return Future.value(
        const Err(ValidationFailure('موجودی حساب نمی‌تواند منفی باشد')),
      );
    }
    return _repository.createAccount(account);
  }
}
