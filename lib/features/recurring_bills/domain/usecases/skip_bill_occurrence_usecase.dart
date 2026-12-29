import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class SkipBillOccurrenceUseCase {
  final RecurringBillRepository _repository;

  const SkipBillOccurrenceUseCase(this._repository);

  Future<Result<void>> call(int occurrenceId, {String? note}) {
    if (occurrenceId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه دوره نامعتبر است')),
      );
    }
    return _repository.skipOccurrence(occurrenceId, note: note);
  }
}
