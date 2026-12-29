import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class PayBillOccurrenceUseCase {
  final RecurringBillRepository _repository;

  const PayBillOccurrenceUseCase(this._repository);

  Future<Result<void>> call(PayBillOccurrenceParams params) {
    if (params.occurrenceId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه دوره نامعتبر است')),
      );
    }
    if (params.paidAmount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ پرداخت باید بزرگ‌تر از صفر باشد')),
      );
    }
    return _repository.payOccurrence(params);
  }
}
