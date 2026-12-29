import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class GetRecurringBillDetailUseCase {
  final RecurringBillRepository _repository;

  const GetRecurringBillDetailUseCase(this._repository);

  Future<Result<RecurringBillSummaryEntity>> call(int billId) {
    if (billId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه هزینه ثابت نامعتبر است')),
      );
    }
    return _repository.getBillDetail(billId);
  }
}
