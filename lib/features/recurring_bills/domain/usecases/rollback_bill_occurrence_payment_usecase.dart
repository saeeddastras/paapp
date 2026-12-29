import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class RollbackBillOccurrencePaymentUseCase {
  final RecurringBillRepository _repository;

  const RollbackBillOccurrencePaymentUseCase(this._repository);

  Future<Result<String?>> call(int occurrenceId) {
    if (occurrenceId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه دوره نامعتبر است')),
      );
    }
    return _repository.rollbackOccurrencePayment(occurrenceId);
  }
}
