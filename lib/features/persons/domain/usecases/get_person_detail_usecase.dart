import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class GetPersonDetailUseCase {
  final PersonRepository _repository;

  const GetPersonDetailUseCase(this._repository);

  Future<Result<PersonDetailEntity>> call(int personId) {
    if (personId <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه شخص معتبر نیست')),
      );
    }
    return _repository.getPersonDetail(personId);
  }
}
