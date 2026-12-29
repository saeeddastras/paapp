import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class UpdateBillOccurrenceAmountUseCase {
  final RecurringBillRepository _repository;

  const UpdateBillOccurrenceAmountUseCase(this._repository);

  Future<Result<void>> call({
    required int occurrenceId,
    required int newExpectedAmount,
    String? note,
  }) {
    if (occurrenceId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه دوره نامعتبر است')),
      );
    }
    if (newExpectedAmount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ دوره باید بزرگ‌تر از صفر باشد')),
      );
    }
    return _repository.updateOccurrenceExpectedAmount(
      occurrenceId: occurrenceId,
      newExpectedAmount: newExpectedAmount,
      note: note,
    );
  }
}
