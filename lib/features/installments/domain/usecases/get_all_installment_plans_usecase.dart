import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class GetAllInstallmentPlansUseCase {
  final InstallmentRepository _repository;

  const GetAllInstallmentPlansUseCase(this._repository);

  Future<Result<List<InstallmentPlanSummaryEntity>>> call() {
    return _repository.getAllPlanSummaries();
  }
}
