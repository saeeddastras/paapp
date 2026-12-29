import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class PayInstallmentUseCase {
  final InstallmentRepository _repository;

  const PayInstallmentUseCase(this._repository);

  Future<Result<int>> call(PayInstallmentParams params) {
    if (params.installmentId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه قسط نامعتبر است')));
    }
    if (params.amount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ پرداخت باید بزرگ‌تر از صفر باشد')),
      );
    }
    return _repository.payInstallment(params);
  }
}
