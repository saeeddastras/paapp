import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class CloseSettlementPeriodUseCase {
  final PersonRepository _repository;

  const CloseSettlementPeriodUseCase(this._repository);

  Future<Result<int>> call({
    required int personId,
    String? note,
  }) {
    if (personId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه شخص معتبر نیست')),
      );
    }
    final trimmedNote = note?.trim() ?? '';
    return _repository.closeSettlementPeriod(
      personId: personId,
      note: trimmedNote.isEmpty ? null : trimmedNote,
    );
  }
}
