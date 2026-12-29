import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:shamsi_date/shamsi_date.dart';

class GetAllRecurringBillsUseCase {
  final RecurringBillRepository _repository;

  const GetAllRecurringBillsUseCase(this._repository);

  Future<Result<List<RecurringBillSummaryEntity>>> call({
    Jalali? targetMonth,
    bool generateOccurrences = true,
  }) async {
    if (generateOccurrences) {
      await _repository.generateOccurrencesForMonth(
        targetMonth ?? JalaliDateUtils.todayJalali(),
        includeNextMonthForWindow: true,
      );
    }
    return _repository.getAllBillSummaries();
  }
}
