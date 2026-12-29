import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class DeleteBillAttachmentUseCase {
  final RecurringBillRepository _repository;

  const DeleteBillAttachmentUseCase(this._repository);

  Future<Result<void>> call(int attachmentId) {
    return _repository.deleteBillAttachment(attachmentId);
  }
}
