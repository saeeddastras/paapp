import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class ReopenSettlementPeriodUseCase {
  final PersonRepository _repository;

  const ReopenSettlementPeriodUseCase(this._repository);

  Future<Result<void>> call({
    required int personId,
    required int checkpointId,
  }) {
    if (personId <= 0 || checkpointId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه دوره یا شخص معتبر نیست')),
      );
    }
    return _repository.reopenSettlementPeriod(
      personId: personId,
      checkpointId: checkpointId,
    );
  }
}
