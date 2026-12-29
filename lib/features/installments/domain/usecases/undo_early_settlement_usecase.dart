import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

class UndoEarlySettlementUseCase {
  final InstallmentRepository _repository;

  const UndoEarlySettlementUseCase(this._repository);

  Future<Result<void>> call(int planId) {
    if (planId <= 0) {
      return Future.value(const Err(ValidationFailure('شناسه طرح نامعتبر است')));
    }
    return _repository.undoEarlySettlement(planId);
  }
}
