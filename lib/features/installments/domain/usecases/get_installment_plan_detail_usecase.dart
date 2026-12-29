import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class GetInstallmentPlanDetailUseCase {
  final InstallmentRepository _repository;

  const GetInstallmentPlanDetailUseCase(this._repository);

  Future<Result<InstallmentPlanSummaryEntity>> call(int planId) {
    if (planId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه طرح نامعتبر است')));
    }
    return _repository.getPlanDetail(planId);
  }
}
