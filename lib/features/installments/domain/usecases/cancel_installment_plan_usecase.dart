import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class CancelInstallmentPlanUseCase {
  final InstallmentRepository _repository;

  const CancelInstallmentPlanUseCase(this._repository);

  Future<Result<void>> call({
    required int planId,
    required bool cancelled,
  }) {
    if (planId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه طرح نامعتبر است')),
      );
    }
    return _repository.setPlanCancelled(planId, cancelled);
  }
}
