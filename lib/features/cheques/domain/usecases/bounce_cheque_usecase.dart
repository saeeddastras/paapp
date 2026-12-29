import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class BounceChequeUseCase {
  final ChequeRepository _repository;

  const BounceChequeUseCase(this._repository);

  Future<Result<void>> call(int chequeId, {String? note}) {
    return _repository.bounceCheque(chequeId, note: note);
  }
}
