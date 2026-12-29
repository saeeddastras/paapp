import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class DeleteChequeUseCase {
  final ChequeRepository _repository;

  const DeleteChequeUseCase(this._repository);

  Future<Result<void>> call(int chequeId) {
    return _repository.deleteCheque(chequeId);
  }
}
