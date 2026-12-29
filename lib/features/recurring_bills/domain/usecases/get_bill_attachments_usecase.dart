import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class GetBillAttachmentsUseCase {
  final RecurringBillRepository _repository;

  const GetBillAttachmentsUseCase(this._repository);

  Future<Result<List<PlanAttachmentEntity>>> call(int billId) {
    return _repository.getBillAttachments(billId);
  }
}
