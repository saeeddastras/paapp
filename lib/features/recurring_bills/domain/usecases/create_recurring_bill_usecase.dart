import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';

class CreateRecurringBillUseCase {
  final RecurringBillRepository _repository;

  const CreateRecurringBillUseCase(this._repository);

  Future<Result<int>> call(CreateRecurringBillParams params) async {
    if (params.title.trim().isEmpty) {
      return const Err(ValidationFailure('عنوان هزینه ثابت نمی‌تواند خالی باشد'));
    }
    if (!params.isVariableAmount && params.defaultAmount <= 0) {
      return const Err(
        ValidationFailure('در هزینه ثابت، مبلغ باید بزرگ‌تر از صفر باشد'),
      );
    }
    if (params.isVariableAmount && params.defaultAmount < 0) {
      return const Err(
        ValidationFailure('مبلغ برآوردی نمی‌تواند منفی باشد'),
      );
    }
    if (params.dueDayOfMonth < 1 || params.dueDayOfMonth > 31) {
      return const Err(
        ValidationFailure('روز سررسید باید بین ۱ تا ۳۱ باشد'),
      );
    }
    if (params.activeMonthsMask <= 0) {
      return const Err(
        ValidationFailure('حداقل یک ماه فعال در سال انتخاب کنید'),
      );
    }
    if (params.endDateEpoch != null) {
      final startJ = JalaliDateUtils.jalaliFromEpoch(params.startDateEpoch);
      final endJ = JalaliDateUtils.jalaliFromEpoch(params.endDateEpoch!);
      if (JalaliDateUtils.compareJalaliDay(endJ, startJ) < 0) {
        return const Err(
          ValidationFailure('تاریخ پایان نمی‌تواند قبل از تاریخ شروع باشد'),
        );
      }
    }

    final result = await _repository.createBill(params);
    if (result is Success<int>) {
      await _repository.generateOccurrencesForMonth(
        JalaliDateUtils.todayJalali(),
        includeNextMonthForWindow: true,
      );
    }
    return result;
  }
}
