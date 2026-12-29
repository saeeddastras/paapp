import 'package:paapp/features/cheques/data/models/cheque.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';

extension ChequeMapper on Cheque {
  ChequeEntity toEntity() {
    return ChequeEntity(
      id: id,
      type: ChequeType.fromCode(type),
      sayadiId: sayadiId,
      amount: amount,
      dueDate: dueDate,
      bankName: bankName,
      accountId: accountId,
      personId: personId,
      installmentId: installmentId,
      billOccurrenceId: billOccurrenceId,
      status: ChequeStatus.fromCode(status),
      isSayadRegistered: isSayadRegistered,
      linkedAccountTxId: linkedAccountTxId,
      receiptPath: receiptPath,
      note: note,
    );
  }
}

extension ChequeEntityMapper on ChequeEntity {
  Cheque toModel() {
    return Cheque(
      id: id,
      type: type.code,
      sayadiId: sayadiId,
      amount: amount,
      dueDate: dueDate,
      bankName: bankName,
      accountId: accountId,
      personId: personId,
      installmentId: installmentId,
      billOccurrenceId: billOccurrenceId,
      status: status.code,
      isSayadRegistered: isSayadRegistered,
      linkedAccountTxId: linkedAccountTxId,
      receiptPath: receiptPath,
      note: note,
    );
  }
}
