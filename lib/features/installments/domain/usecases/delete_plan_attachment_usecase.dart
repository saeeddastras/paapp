import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class DeletePlanAttachmentUseCase {
  final InstallmentRepository _repository;

  const DeletePlanAttachmentUseCase(this._repository);

  Future<Result<void>> call(int attachmentId) {
    return _repository.deletePlanAttachment(attachmentId);
  }
}
