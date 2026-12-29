import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class GetPlanAttachmentsUseCase {
  final InstallmentRepository _repository;

  const GetPlanAttachmentsUseCase(this._repository);

  Future<Result<List<PlanAttachmentEntity>>> call(int planId) {
    return _repository.getPlanAttachments(planId);
  }
}
