import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class CreateChequeUseCase {
  final ChequeRepository _repository;

  const CreateChequeUseCase(this._repository);

  Future<Result<int>> call(CreateChequeParams params) {
    if (params.amount <= 0) {
      return Future.value(
        const Err(ValidationFailure('مبلغ چک باید بزرگ‌تر از صفر باشد')),
      );
    }
    if (params.bankName.trim().isEmpty) {
      return Future.value(
        const Err(ValidationFailure('نام بانک صادرکننده چک الزامی است')),
      );
    }
    final normalizedSayadi =
        InstallmentPlanSanitizer.normalizeSayadiId(params.sayadiId);
    if (normalizedSayadi != null &&
        !InstallmentPlanSanitizer.isValidSayadiId(normalizedSayadi)) {
      return Future.value(
        const Err(ValidationFailure('شناسه صیادی باید دقیقاً ۱۶ رقم باشد')),
      );
    }
    return _repository.createCheque(
      CreateChequeParams(
        type: params.type,
        sayadiId: normalizedSayadi,
        amount: params.amount,
        dueDateEpoch: params.dueDateEpoch,
        bankName: params.bankName.trim(),
        accountId: params.accountId,
        personId: params.personId,
        installmentId: params.installmentId,
        billOccurrenceId: params.billOccurrenceId,
        isSayadRegistered: params.isSayadRegistered,
        receiptPath: params.receiptPath,
        note: params.note,
      ),
    );
  }
}
