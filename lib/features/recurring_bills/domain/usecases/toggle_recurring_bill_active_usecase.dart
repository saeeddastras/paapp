import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class ToggleRecurringBillActiveUseCase {
  final RecurringBillRepository _repository;

  const ToggleRecurringBillActiveUseCase(this._repository);

  Future<Result<void>> call(int billId, bool isActive) async {
    if (billId <= 0) {
      return const Err(ValidationFailure('شناسه هزینه ثابت نامعتبر است'));
    }
    final res = await _repository.toggleBillActive(billId, isActive);
    if (res is Success<void> && isActive) {
      await _repository.generateOccurrencesForMonth(
        JalaliDateUtils.todayJalali(),
        includeNextMonthForWindow: true,
      );
    }
    return res;
  }
}
