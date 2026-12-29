import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';

class CreateChequeParams {
  final ChequeType type;
  final String? sayadiId;
  final int amount;
  final int dueDateEpoch;
  final String bankName;
  final int? accountId;
  final int? personId;
  final int? installmentId;
  final int? billOccurrenceId;
  final bool isSayadRegistered;
  final String? receiptPath;
  final String? note;

  const CreateChequeParams({
    required this.type,
    this.sayadiId,
    required this.amount,
    required this.dueDateEpoch,
    required this.bankName,
    this.accountId,
    this.personId,
    this.installmentId,
    this.billOccurrenceId,
    this.isSayadRegistered = true,
    this.receiptPath,
    this.note,
  });
}

class UpdateChequeParams {
  final int chequeId;
  final ChequeType type;
  final String? sayadiId;
  final int amount;
  final int dueDateEpoch;
  final String bankName;
  final int? accountId;
  final int? personId;
  final bool isSayadRegistered;
  final String? receiptPath;
  final bool clearReceiptPath;
  final String? note;

  const UpdateChequeParams({
    required this.chequeId,
    required this.type,
    this.sayadiId,
    required this.amount,
    required this.dueDateEpoch,
    required this.bankName,
    this.accountId,
    this.personId,
    this.isSayadRegistered = true,
    this.receiptPath,
    this.clearReceiptPath = false,
    this.note,
  });
}

class PassChequeParams {
  final int chequeId;
  final int accountId;
  final int passDateEpoch;
  final String? note;

  const PassChequeParams({
    required this.chequeId,
    required this.accountId,
    required this.passDateEpoch,
    this.note,
  });
}

abstract interface class ChequeRepository {
  Future<Result<List<ChequeEntity>>> getAllCheques();

  Future<Result<List<ChequeEntity>>> getChequesByInstallment(int installmentId);

  Future<Result<List<ChequeEntity>>> getChequesByBillOccurrence(
    int billOccurrenceId,
  );

  Future<Result<int>> createCheque(CreateChequeParams params);

  Future<Result<void>> updateCheque(UpdateChequeParams params);

  Future<Result<void>> passCheque(PassChequeParams params);

  Future<Result<void>> bounceCheque(int chequeId, {String? note});

  Future<Result<void>> returnCheque(int chequeId, {String? note});

  Future<Result<void>> revertToPending(int chequeId);

  Future<Result<void>> deleteCheque(int chequeId);
}
