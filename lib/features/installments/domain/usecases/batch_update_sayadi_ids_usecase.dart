import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class BatchUpdateSayadiIdsUseCase {
  final InstallmentRepository _repository;

  const BatchUpdateSayadiIdsUseCase(this._repository);

  Future<Result<void>> call({
    required int planId,
    required Map<int, String?> sayadiByInstallmentId,
  }) {
    if (planId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه طرح نامعتبر است')),
      );
    }
    final err = InstallmentPlanSanitizer.validateSayadiList(
      sayadiByInstallmentId.values,
    );
    if (err != null) {
      return Future.value(Err(ValidationFailure(err)));
    }
    final normalizedMap = <int, String?>{
      for (final entry in sayadiByInstallmentId.entries)
        entry.key: InstallmentPlanSanitizer.normalizeSayadiId(entry.value),
    };
    return _repository.batchUpdateSayadiIds(planId, normalizedMap);
  }
}
