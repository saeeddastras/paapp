import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class AddPlanAttachmentUseCase {
  final InstallmentRepository _repository;

  const AddPlanAttachmentUseCase(this._repository);

  Future<Result<int>> call({
    required int planId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) {
    if (filePath.trim().isEmpty) {
      return Future.value(
        const Err(ValidationFailure('فایل پیوست انتخاب نشده است')),
      );
    }
    return _repository.addPlanAttachment(
      planId: planId,
      kind: kind,
      title: title,
      filePath: filePath.trim(),
    );
  }
}
