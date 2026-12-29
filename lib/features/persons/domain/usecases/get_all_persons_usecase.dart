import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class GetAllPersonsUseCase {
  final PersonRepository _repository;

  const GetAllPersonsUseCase(this._repository);

  Future<Result<List<PersonEntity>>> call() => _repository.getAllPersons();
}
