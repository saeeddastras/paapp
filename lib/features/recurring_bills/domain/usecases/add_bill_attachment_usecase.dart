import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class AddBillAttachmentUseCase {
  final RecurringBillRepository _repository;

  const AddBillAttachmentUseCase(this._repository);

  Future<Result<int>> call({
    required int billId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) {
    if (filePath.trim().isEmpty) {
      return Future.value(
        const Err(ValidationFailure('فایل پیوست انتخاب نشده است')),
      );
    }
    return _repository.addBillAttachment(
      billId: billId,
      kind: kind,
      title: title,
      filePath: filePath.trim(),
    );
  }
}
