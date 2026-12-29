import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class DeleteRecurringBillUseCase {
  final RecurringBillRepository _repository;

  const DeleteRecurringBillUseCase(this._repository);

  Future<Result<List<String>>> call(int billId) {
    if (billId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه هزینه ثابت نامعتبر است')),
      );
    }
    return _repository.deleteBill(billId);
  }
}
