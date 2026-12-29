import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class CreateInstallmentPlanUseCase {
  final InstallmentRepository _repository;

  const CreateInstallmentPlanUseCase(this._repository);

  Future<Result<int>> call(CreateInstallmentPlanParams params) {
    final clean = InstallmentPlanSanitizer.sanitizeCreateParams(params);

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
    if (clean.totalCount <= 0 || clean.totalCount > 360) {
      return Future.value(
        const Err(ValidationFailure('تعداد اقساط باید بین ۱ تا ۳۶۰ باشد')),
      );
    }
    if (clean.initialPaidCount < 0 ||
        clean.initialPaidCount > clean.totalCount) {
      return Future.value(
        const Err(
          ValidationFailure(
            'تعداد اقساط پرداخت‌شده نمی‌تواند منفی یا بیشتر از تعداد کل اقساط باشد',
          ),
        ),
      );
    }
    if (clean.totalAmount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ کل باید بزرگ‌تر از صفر باشد')),
      );
    }
    if (clean.scheduleRows.length != clean.totalCount) {
      return Future.value(
        const Err(ValidationFailure('تعداد ردیف‌های جدول اقساط نامعتبر است')),
      );
    }
    if (clean.scheduleRows.where((r) => r.isInitiallyPaid).length !=
        clean.initialPaidCount) {
      return Future.value(
        const Err(
          ValidationFailure(
            'تعداد اقساط پرداخت‌شده با جدول اقساط هم‌خوانی ندارد',
          ),
        ),
      );
    }
    if (clean.scheduleRows.any((r) => r.amount <= 0)) {
      return Future.value(
        const Err(ValidationFailure('مبلغ تمام اقساط باید بزرگ‌تر از صفر باشد')),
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

    if (clean.paymentMethod.isCheque) {
      final sayadiErr = InstallmentPlanSanitizer.validateSayadiList(
        clean.scheduleRows.map((r) => r.chequeSayadiId),
      );
      if (sayadiErr != null) {
        return Future.value(Err(ValidationFailure(sayadiErr)));
      }
    }

    return _repository.createPlan(clean);
  }
}
