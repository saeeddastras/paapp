import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class RenewRecurringBillUseCase {
  final RecurringBillRepository _repository;

  const RenewRecurringBillUseCase(this._repository);

  Future<Result<int>> call(RenewRecurringBillParams params) async {
    if (params.oldBillId <= 0) {
      return const Err(ValidationFailure('شناسه هزینه ثابت نامعتبر است'));
    }
    if (params.newDefaultAmount <= 0) {
      return const Err(
        ValidationFailure('مبلغ جدید قرارداد باید بزرگ‌تر از صفر باشد'),
      );
    }
    if (params.newDueDayOfMonth != null &&
        (params.newDueDayOfMonth! < 1 || params.newDueDayOfMonth! > 31)) {
      return const Err(
        ValidationFailure('روز سررسید باید بین ۱ تا ۳۱ باشد'),
      );
    }
    if (params.newEndDateEpoch != null) {
      final startJ = JalaliDateUtils.jalaliFromEpoch(params.newStartDateEpoch);
      final endJ = JalaliDateUtils.jalaliFromEpoch(params.newEndDateEpoch!);
      if (JalaliDateUtils.compareJalaliDay(endJ, startJ) < 0) {
        return const Err(
          ValidationFailure('تاریخ پایان قرارداد جدید نمی‌تواند قبل از شروع باشد'),
        );
      }
    }

    final res = await _repository.renewBill(params);
    if (res is Success<int>) {
      await _repository.generateOccurrencesForMonth(
        JalaliDateUtils.todayJalali(),
        includeNextMonthForWindow: true,
      );
    }
    return res;
  }
}
