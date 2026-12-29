import 'package:paapp/features/accounts/data/models/category.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_dao.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';

class RecurringBillLocalDataSource {
  final RecurringBillDao _dao;

  const RecurringBillLocalDataSource(this._dao);

  Future<List<RecurringBill>> getAllBills() => _dao.getAllBills();

  Future<List<RecurringBill>> getActiveBills() => _dao.getActiveBills();

  Future<RecurringBill?> getBillById(int billId) => _dao.getBillById(billId);

  Future<int> insertBill(RecurringBill bill) => _dao.insertBill(bill);

  Future<void> updateBill(RecurringBill bill) => _dao.updateBill(bill);

  Future<void> updateBillAndPendingOccurrencesAtomic(
    RecurringBill updatedBill,
  ) =>
      _dao.updateBillAndPendingOccurrencesAtomic(updatedBill);

  Future<List<BillOccurrence>> getAllOccurrences() => _dao.getAllOccurrences();

  Future<List<BillOccurrence>> getOccurrencesByBill(int billId) =>
      _dao.getOccurrencesByBill(billId);

  Future<BillOccurrence?> getOccurrenceById(int id) =>
      _dao.getOccurrenceById(id);

  Future<List<BillOccurrence>> getPendingOccurrencesUpTo(int maxDueEpoch) =>
      _dao.getPendingOccurrencesUpTo(maxDueEpoch);

  Future<void> insertOccurrencesIgnore(List<BillOccurrence> occurrences) async {
    if (occurrences.isEmpty) return;
    await _dao.insertOccurrencesIgnore(occurrences);
  }

  Future<void> payOccurrenceAtomic({
    required int occurrenceId,
    required int paidAmount,
    required int paidDate,
    int? accountId,
    String? txNote,
    int? categoryId,
    String? trackingCode,
    String? receiptPath,
    String? note,
  }) =>
      _dao.payOccurrenceAtomic(
        occurrenceId,
        paidAmount,
        paidDate,
        accountId,
        txNote,
        categoryId,
        trackingCode,
        receiptPath,
        note,
      );

  Future<String?> rollbackOccurrencePaymentAtomic(int occurrenceId) async {
    final path = await _dao.rollbackOccurrencePaymentAtomic(occurrenceId);
    return path.isEmpty ? null : path;
  }

  Future<void> skipOccurrenceAtomic(int occurrenceId, {String? note}) =>
      _dao.skipOccurrenceAtomic(occurrenceId, note);

  Future<void> unskipOccurrenceAtomic(int occurrenceId) =>
      _dao.unskipOccurrenceAtomic(occurrenceId);

  Future<void> updateOccurrenceAmountAtomic({
    required int occurrenceId,
    required int newExpectedAmount,
    String? note,
  }) =>
      _dao.updateOccurrenceAmountAtomic(
        occurrenceId,
        newExpectedAmount,
        note,
      );

  Future<int> renewBillAtomic(int oldBillId, RecurringBill newBill) =>
      _dao.renewBillAtomic(oldBillId, newBill);

  Future<List<String>> deleteBillAndCollectOrphanReceipts(int billId) =>
      _dao.deleteBillAndCollectReceiptsAtomic(billId);

  Future<List<PlanAttachment>> getAttachmentsByBill(int billId) =>
      _dao.getAttachmentsByBill(billId);

  Future<int> insertAttachment(PlanAttachment attachment) =>
      _dao.insertAttachment(attachment);

  Future<String?> deleteAttachmentAndCollectOrphan(int attachmentId) async {
    final path = await _dao.deleteAttachmentAndCollectOrphanAtomic(attachmentId);
    return path.isEmpty ? null : path;
  }

  Future<bool> isReceiptPathReferenced(String receiptPath) async {
    final occs = await _dao.getOccurrencesByReceiptPath(receiptPath);
    if (occs.isNotEmpty) return true;
    final payments = await _dao.getInstallmentPaymentsByReceiptPath(receiptPath);
    if (payments.isNotEmpty) return true;
    final txs = await _dao.getTransactionsByReceiptPath(receiptPath);
    if (txs.isNotEmpty) return true;
    final attachments = await _dao.getAttachmentsByFilePath(receiptPath);
    if (attachments.isNotEmpty) return true;
    final cheques = await _dao.getChequesByReceiptPath(receiptPath);
    return cheques.isNotEmpty;
  }

  Future<List<Category>> getExpenseCategories() async {
    final existing = await _dao.getExpenseCategories();
    if (existing.isNotEmpty) return existing;

    const defaults = [
      Category(
        name: 'مسکن و اجاره',
        type: 'EXPENSE',
        iconName: 'home',
        colorHex: '#4D91AE',
      ),
      Category(
        name: 'قبوض (آب، برق، گاز)',
        type: 'EXPENSE',
        iconName: 'bolt',
        colorHex: '#D97706',
      ),
      Category(
        name: 'شارژ ساختمان',
        type: 'EXPENSE',
        iconName: 'apartment',
        colorHex: '#0284C7',
      ),
      Category(
        name: 'اینترنت و اشتراک',
        type: 'EXPENSE',
        iconName: 'wifi',
        colorHex: '#7C3AED',
      ),
      Category(
        name: 'بیمه',
        type: 'EXPENSE',
        iconName: 'shield',
        colorHex: '#059669',
      ),
      Category(
        name: 'آموزش و ایاب‌ذهاب',
        type: 'EXPENSE',
        iconName: 'school',
        colorHex: '#E11D48',
      ),
      Category(
        name: 'سایر هزینه‌های ثابت',
        type: 'EXPENSE',
        iconName: 'receipt',
        colorHex: '#64748B',
      ),
    ];
    for (final cat in defaults) {
      await _dao.insertCategory(cat);
    }
    return _dao.getExpenseCategories();
  }
}
