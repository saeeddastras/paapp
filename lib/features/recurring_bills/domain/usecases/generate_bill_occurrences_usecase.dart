import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:shamsi_date/shamsi_date.dart';

class GenerateBillOccurrencesUseCase {
  final RecurringBillRepository _repository;

  const GenerateBillOccurrencesUseCase(this._repository);

  Future<Result<int>> call({
    Jalali? targetMonth,
    bool includeNextMonthForWindow = false,
  }) {
    return _repository.generateOccurrencesForMonth(
      targetMonth ?? JalaliDateUtils.todayJalali(),
      includeNextMonthForWindow: includeNextMonthForWindow,
    );
  }
}
