import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class RevertChequeToPendingUseCase {
  final ChequeRepository _repository;

  const RevertChequeToPendingUseCase(this._repository);

  Future<Result<void>> call(int chequeId) {
    return _repository.revertToPending(chequeId);
  }
}
