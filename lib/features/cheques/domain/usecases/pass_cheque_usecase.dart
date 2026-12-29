import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';

class PassChequeUseCase {
  final ChequeRepository _repository;

  const PassChequeUseCase(this._repository);

  Future<Result<void>> call(PassChequeParams params) {
    return _repository.passCheque(params);
  }
}
