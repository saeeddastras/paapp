import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class UpdateChequeUseCase {
  final ChequeRepository _repository;

  const UpdateChequeUseCase(this._repository);

  Future<Result<void>> call(UpdateChequeParams params) {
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
    return _repository.updateCheque(
      UpdateChequeParams(
        chequeId: params.chequeId,
        type: params.type,
        sayadiId: normalizedSayadi,
        amount: params.amount,
        dueDateEpoch: params.dueDateEpoch,
        bankName: params.bankName.trim(),
        accountId: params.accountId,
        personId: params.personId,
        isSayadRegistered: params.isSayadRegistered,
        receiptPath: params.receiptPath,
        clearReceiptPath: params.clearReceiptPath,
        note: params.note,
      ),
    );
  }
}
