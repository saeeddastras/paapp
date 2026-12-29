import 'package:paapp/features/cheques/data/datasources/cheque_dao.dart';
import 'package:paapp/features/cheques/data/models/cheque.dart';

class ChequeLocalDataSource {
  final ChequeDao _dao;

  const ChequeLocalDataSource(this._dao);

  Future<List<Cheque>> getAllCheques() => _dao.getAllCheques();

  Future<Cheque?> getChequeById(int id) => _dao.getChequeById(id);

  Future<List<Cheque>> getPendingNonInstallmentIssuedChequesUpTo(
    int maxDueEpoch,
  ) =>
      _dao.getPendingNonInstallmentIssuedChequesUpTo(maxDueEpoch);

  Future<List<Cheque>> getPendingIssuedCheques() =>
      _dao.getPendingIssuedCheques();

  Future<List<Cheque>> getChequesByInstallment(int installmentId) =>
      _dao.getChequesByInstallment(installmentId);

  Future<List<Cheque>> getChequesByBillOccurrence(int billOccurrenceId) =>
      _dao.getChequesByBillOccurrence(billOccurrenceId);

  Future<int> insertCheque(Cheque cheque) => _dao.insertCheque(cheque);

  Future<void> updateCheque(Cheque cheque) => _dao.updateCheque(cheque);

  Future<void> passChequeAtomic({
    required int chequeId,
    required int? accountId,
    required int passDateEpoch,
    String? txNote,
    String? note,
    required int createdAt,
  }) =>
      _dao.passChequeAtomic(
        chequeId,
        accountId,
        passDateEpoch,
        txNote,
        note,
        createdAt,
      );

  Future<void> revertChequeToPendingAtomic(int chequeId) =>
      _dao.revertChequeToPendingAtomic(chequeId);

  Future<void> updateChequeStatusAtomic(
    int chequeId,
    String newStatus, {
    String? note,
  }) =>
      _dao.updateChequeStatusAtomic(chequeId, newStatus, note);

  Future<String?> deleteChequeAndCollectReceiptAtomic(int chequeId) async {
    final path = await _dao.deleteChequeAndCollectReceiptAtomic(chequeId);
    return path.isEmpty ? null : path;
  }

  Future<bool> isReceiptPathReferenced(String receiptPath) async {
    final cheques = await _dao.getChequesByReceiptPath(receiptPath);
    if (cheques.isNotEmpty) return true;
    final payments = await _dao.getInstallmentPaymentsByReceiptPath(receiptPath);
    if (payments.isNotEmpty) return true;
    final occs = await _dao.getOccurrencesByReceiptPath(receiptPath);
    if (occs.isNotEmpty) return true;
    final txs = await _dao.getTransactionsByReceiptPath(receiptPath);
    if (txs.isNotEmpty) return true;
    final attachments = await _dao.getAttachmentsByFilePath(receiptPath);
    return attachments.isNotEmpty;
  }
}
