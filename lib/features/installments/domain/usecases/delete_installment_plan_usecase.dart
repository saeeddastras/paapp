import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class DeleteInstallmentPlanUseCase {
  final InstallmentRepository _repository;

  const DeleteInstallmentPlanUseCase(this._repository);

  Future<Result<List<String>>> call(int planId) {
    if (planId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه طرح نامعتبر است')));
    }
    return _repository.deletePlan(planId);
  }
}
