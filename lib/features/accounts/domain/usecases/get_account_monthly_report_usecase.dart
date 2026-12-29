import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/accounts/domain/entities/account_monthly_report_entity.dart';
import 'package:paapp/features/accounts/domain/repositories/account_repository.dart';

class GetAccountMonthlyReportUseCase {
  final AccountRepository _repository;

  const GetAccountMonthlyReportUseCase(this._repository);

  Future<Result<AccountMonthlyReportEntity>> call(
    int accountId, {
    int days = 30,
  }) {
    if (accountId <= 0) {
      return Future.value(
        const Err(ValidationFailure(AppStrings.accountNotFoundError)),
      );
    }
    return _repository.getAccountMonthlyReport(accountId, days: days);
  }
}
