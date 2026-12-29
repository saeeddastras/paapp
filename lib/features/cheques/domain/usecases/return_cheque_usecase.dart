import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class ReturnChequeUseCase {
  final ChequeRepository _repository;

  const ReturnChequeUseCase(this._repository);

  Future<Result<void>> call(int chequeId, {String? note}) {
    return _repository.returnCheque(chequeId, note: note);
  }
}
