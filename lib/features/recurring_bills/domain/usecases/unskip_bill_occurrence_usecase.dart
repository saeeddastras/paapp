import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class UnskipBillOccurrenceUseCase {
  final RecurringBillRepository _repository;

  const UnskipBillOccurrenceUseCase(this._repository);

  Future<Result<void>> call(int occurrenceId) {
    if (occurrenceId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه دوره نامعتبر است')),
      );
    }
    return _repository.unskipOccurrence(occurrenceId);
  }
}
