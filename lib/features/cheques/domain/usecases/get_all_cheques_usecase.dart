import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class GetAllChequesUseCase {
  final ChequeRepository _repository;

  const GetAllChequesUseCase(this._repository);

  Future<Result<List<ChequeEntity>>> call() {
    return _repository.getAllCheques();
  }
}
