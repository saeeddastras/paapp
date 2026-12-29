import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class DeletePersonEntryUseCase {
  final PersonRepository _repository;

  const DeletePersonEntryUseCase(this._repository);

  Future<Result<void>> call(int entryId) {
    if (entryId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه ردیف معتبر نیست')),
      );
    }
    return _repository.deletePersonEntry(entryId);
  }
}
