import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class UpdateInstallmentPlanUseCase {
  final InstallmentRepository _repository;

  const UpdateInstallmentPlanUseCase(this._repository);

  Future<Result<void>> call(UpdateInstallmentPlanParams params) {
    if (params.planId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه طرح نامعتبر است')),
      );
    }
    final clean = InstallmentPlanSanitizer.sanitizeUpdateParams(params);
    if (clean.title.isEmpty) {
      return Future.value(
        const Err(ValidationFailure('عنوان وام یا تعهد قسطی الزامی است')),
      );
    }
    if (clean.providerName.isEmpty) {
      return Future.value(
        const Err(ValidationFailure('نام بانک یا ارائه‌دهنده الزامی است')),
      );
    }
    if (clean.guarantees.any(
      (g) =>
          g.guaranteeType == GuaranteeType.guarantor &&
          (g.name?.trim().isEmpty ?? true),
    )) {
      return Future.value(
        const Err(ValidationFailure('در صورت انتخاب ضامن، نام ضامن الزامی است')),
      );
    }
    if (clean.penaltyRate != null && clean.penaltyRate! < 0) {
      return Future.value(
        const Err(ValidationFailure('نرخ جریمه نمی‌تواند منفی باشد')),
      );
    }
    if (clean.interestRate != null && clean.interestRate! < 0) {
      return Future.value(
        const Err(ValidationFailure('نرخ سود نمی‌تواند منفی باشد')),
      );
    }

    return _repository.updatePlanMetadata(clean);
  }
}
