import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class EarlySettlePlanUseCase {
  final InstallmentRepository _repository;

  const EarlySettlePlanUseCase(this._repository);

  Future<Result<void>> call(EarlySettlePlanParams params) {
    if (params.planId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه طرح نامعتبر است')));
    }
    if (params.discountAmount < 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ تخفیف نمی‌تواند منفی باشد')),
      );
    }
    return _repository.earlySettlePlan(params);
  }
}
