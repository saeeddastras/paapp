import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class RollbackInstallmentPaymentUseCase {
  final InstallmentRepository _repository;

  const RollbackInstallmentPaymentUseCase(this._repository);

  Future<Result<String?>> call(int paymentId) {
    if (paymentId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه پرداخت نامعتبر است')),
      );
    }
    return _repository.rollbackPayment(paymentId);
  }
}
