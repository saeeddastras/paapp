import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class GetInstallmentPaymentsUseCase {
  final InstallmentRepository _repository;

  const GetInstallmentPaymentsUseCase(this._repository);

  Future<Result<List<InstallmentPaymentEntity>>> call(int installmentId) {
    if (installmentId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه قسط نامعتبر است')));
    }
    return _repository.getPaymentsByInstallment(installmentId);
  }

  Future<Result<List<InstallmentPaymentEntity>>> byPlan(int planId) {
    if (planId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه طرح نامعتبر است')));
    }
    return _repository.getPaymentsByPlan(planId);
  }
}
