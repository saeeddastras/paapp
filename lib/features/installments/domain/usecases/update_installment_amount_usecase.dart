import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class UpdateInstallmentAmountUseCase {
  final InstallmentRepository _repository;

  const UpdateInstallmentAmountUseCase(this._repository);

  Future<Result<void>> call(UpdateInstallmentAmountParams params) {
    if (params.installmentId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه قسط نامعتبر است')));
    }
    if (params.newAmount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ قسط باید بزرگ‌تر از صفر باشد')),
      );
    }
    final normalizedSayadi = InstallmentPlanSanitizer.normalizeSayadiId(
      params.chequeSayadiId,
    );
    if (normalizedSayadi != null &&
        !InstallmentPlanSanitizer.isValidSayadiId(normalizedSayadi)) {
      return Future.value(
        const Err(ValidationFailure('شناسه صیادی باید دقیقاً ۱۶ رقم باشد')),
      );
    }
    return _repository.updateInstallmentAmount(
      UpdateInstallmentAmountParams(
        installmentId: params.installmentId,
        newAmount: params.newAmount,
        applyToFollowingUnpaid: params.applyToFollowingUnpaid,
        chequeSayadiId: normalizedSayadi,
        note: params.note,
      ),
    );
  }
}
