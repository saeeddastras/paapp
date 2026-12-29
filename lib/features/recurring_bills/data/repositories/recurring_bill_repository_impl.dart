import 'dart:convert';

import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/data/mappers/installment_mapper.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/recurring_bills/data/datasources/recurring_bill_local_datasource.dart';
import 'package:paapp/features/recurring_bills/data/mappers/recurring_bill_mapper.dart';
import 'package:paapp/features/recurring_bills/data/models/bill_occurrence.dart';
import 'package:paapp/features/recurring_bills/data/models/recurring_bill.dart';
import 'package:paapp/features/recurring_bills/domain/entities/expense_category_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:paapp/features/recurring_bills/domain/repositories/recurring_bill_repository.dart';
import 'package:paapp/features/recurring_bills/domain/services/bill_occurrence_generator.dart';
import 'package:shamsi_date/shamsi_date.dart';

class RecurringBillRepositoryImpl implements RecurringBillRepository {
  final RecurringBillLocalDataSource _localDataSource;
  final ImageStorageService? _imageStorageService;

  const RecurringBillRepositoryImpl(
    this._localDataSource, {
    ImageStorageService? imageStorageService,
  }) : _imageStorageService = imageStorageService;

  @override
  Future<Result<List<RecurringBillSummaryEntity>>>
      getAllBillSummaries() async {
    try {
      final bills = await _localDataSource.getAllBills();
      final occurrences = await _localDataSource.getAllOccurrences();

      final grouped = <int, List<BillOccurrence>>{};
      for (final occ in occurrences) {
        grouped.putIfAbsent(occ.billId, () => []).add(occ);
      }

      final summaries = bills.map((bill) {
        final rows = bill.id != null
            ? (grouped[bill.id!] ?? const <BillOccurrence>[])
            : const <BillOccurrence>[];
        return RecurringBillSummaryEntity(
          bill: bill.toEntity(),
          occurrences: rows.map((o) => o.toEntity()).toList(),
        );
      }).toList();

      return Success(summaries);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<RecurringBillSummaryEntity>> getBillDetail(int billId) async {
    try {
      final bill = await _localDataSource.getBillById(billId);
      if (bill == null) {
        return const Err(DatabaseFailure('هزینه ثابت مورد نظر یافت نشد'));
      }
      final occurrences = await _localDataSource.getOccurrencesByBill(billId);
      return Success(
        RecurringBillSummaryEntity(
          bill: bill.toEntity(),
          occurrences: occurrences.map((o) => o.toEntity()).toList(),
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> generateOccurrencesForMonth(
    Jalali targetMonth, {
    bool includeNextMonthForWindow = false,
  }) async {
    try {
      final activeBills = await _localDataSource.getActiveBills();
      if (activeBills.isEmpty) return const Success(0);

      final existingOccurrences = await _localDataSource.getAllOccurrences();
      final generated = BillOccurrenceGenerator.generateForMonthRange(
        bills: activeBills.map((b) => b.toEntity()).toList(),
        fromMonth: targetMonth,
        monthCount: includeNextMonthForWindow ? 2 : 1,
        existingOccurrences:
            existingOccurrences.map((o) => o.toEntity()).toList(),
      );

      if (generated.isNotEmpty) {
        await _localDataSource.insertOccurrencesIgnore(
          generated.map((e) => e.toModel()).toList(),
        );
      }
      return Success(generated.length);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> createBill(CreateRecurringBillParams params) async {
    try {
      final now = JalaliDateUtils.nowEpochUtc();
      final model = RecurringBill(
        title: params.title.trim(),
        billKind: params.billKind.code,
        billIdentifier: _trimOrNull(params.billIdentifier),
        categoryId: params.categoryId,
        defaultAmount: params.defaultAmount,
        isVariableAmount: params.isVariableAmount,
        billingCycle: params.billingCycle.code,
        dueDayOfMonth: params.dueDayOfMonth.clamp(1, 31),
        paymentMethod: params.paymentMethod.code,
        activeMonthsMask: params.activeMonthsMask,
        personId: params.personId,
        defaultAccountId: params.defaultAccountId,
        reminderDaysJson: jsonEncode(params.reminderDays),
        renewalReminderDays: params.renewalReminderDays,
        startDate: JalaliDateUtils.normalizeEpochToNoon(params.startDateEpoch),
        endDate: params.endDateEpoch == null
            ? null
            : JalaliDateUtils.normalizeEpochToNoon(params.endDateEpoch!),
        isActive: params.isActive,
        note: _trimOrNull(params.note),
        createdAt: now,
      );
      final id = await _localDataSource.insertBill(model);
      return Success(id);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateBill(UpdateRecurringBillParams params) async {
    try {
      final existing = await _localDataSource.getBillById(params.billId);
      if (existing == null) {
        return const Err(DatabaseFailure('هزینه ثابت مورد نظر یافت نشد'));
      }
      final updated = RecurringBill(
        id: existing.id,
        title: params.title.trim(),
        billKind: params.billKind.code,
        billIdentifier: _trimOrNull(params.billIdentifier),
        categoryId: params.categoryId,
        defaultAmount: params.defaultAmount,
        isVariableAmount: params.isVariableAmount,
        billingCycle: params.billingCycle.code,
        dueDayOfMonth: params.dueDayOfMonth.clamp(1, 31),
        paymentMethod: params.paymentMethod.code,
        activeMonthsMask: params.activeMonthsMask,
        personId: params.personId,
        defaultAccountId: params.defaultAccountId,
        reminderDaysJson: jsonEncode(params.reminderDays),
        renewalReminderDays: params.renewalReminderDays,
        startDate: JalaliDateUtils.normalizeEpochToNoon(params.startDateEpoch),
        endDate: params.endDateEpoch == null
            ? null
            : JalaliDateUtils.normalizeEpochToNoon(params.endDateEpoch!),
        isActive: params.isActive,
        note: _trimOrNull(params.note),
        createdAt: existing.createdAt,
      );
      await _localDataSource.updateBillAndPendingOccurrencesAtomic(updated);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> renewBill(RenewRecurringBillParams params) async {
    try {
      final oldBill = await _localDataSource.getBillById(params.oldBillId);
      if (oldBill == null) {
        return const Err(DatabaseFailure('هزینه ثابت قبلی یافت نشد'));
      }
      final now = JalaliDateUtils.nowEpochUtc();
      final newBill = RecurringBill(
        title: oldBill.title,
        billKind: oldBill.billKind,
        billIdentifier: oldBill.billIdentifier,
        categoryId: oldBill.categoryId,
        defaultAmount: params.newDefaultAmount,
        isVariableAmount: oldBill.isVariableAmount,
        billingCycle: oldBill.billingCycle,
        dueDayOfMonth:
            (params.newDueDayOfMonth ?? oldBill.dueDayOfMonth).clamp(1, 31),
        paymentMethod: oldBill.paymentMethod,
        activeMonthsMask: oldBill.activeMonthsMask,
        personId: oldBill.personId,
        defaultAccountId: oldBill.defaultAccountId,
        reminderDaysJson: oldBill.reminderDaysJson,
        renewalReminderDays:
            params.renewalReminderDays ?? oldBill.renewalReminderDays,
        startDate:
            JalaliDateUtils.normalizeEpochToNoon(params.newStartDateEpoch),
        endDate: params.newEndDateEpoch == null
            ? null
            : JalaliDateUtils.normalizeEpochToNoon(params.newEndDateEpoch!),
        isActive: true,
        note: _trimOrNull(params.note) ?? oldBill.note,
        createdAt: now,
      );
      final newId = await _localDataSource.renewBillAtomic(
        params.oldBillId,
        newBill,
      );
      return Success(newId);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> toggleBillActive(int billId, bool isActive) async {
    try {
      final existing = await _localDataSource.getBillById(billId);
      if (existing == null) {
        return const Err(DatabaseFailure('هزینه ثابت مورد نظر یافت نشد'));
      }
      await _localDataSource.updateBill(
        RecurringBill(
          id: existing.id,
          title: existing.title,
          billKind: existing.billKind,
          billIdentifier: existing.billIdentifier,
          categoryId: existing.categoryId,
          defaultAmount: existing.defaultAmount,
          isVariableAmount: existing.isVariableAmount,
          billingCycle: existing.billingCycle,
          dueDayOfMonth: existing.dueDayOfMonth,
          paymentMethod: existing.paymentMethod,
          activeMonthsMask: existing.activeMonthsMask,
          personId: existing.personId,
          defaultAccountId: existing.defaultAccountId,
          reminderDaysJson: existing.reminderDaysJson,
          renewalReminderDays: existing.renewalReminderDays,
          startDate: existing.startDate,
          endDate: existing.endDate,
          isActive: isActive,
          note: existing.note,
          createdAt: existing.createdAt,
        ),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<String>>> deleteBill(int billId) async {
    try {
      final orphans =
          await _localDataSource.deleteBillAndCollectOrphanReceipts(billId);
      for (final path in orphans) {
        await _imageStorageService?.deleteReceipt(path);
      }
      return Success(orphans);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> payOccurrence(PayBillOccurrenceParams params) async {
    try {
      final occurrence =
          await _localDataSource.getOccurrenceById(params.occurrenceId);
      if (occurrence == null) {
        return const Err(DatabaseFailure('دوره مورد نظر یافت نشد'));
      }
      final bill = await _localDataSource.getBillById(occurrence.billId);
      final normalizedPaidDate =
          JalaliDateUtils.normalizeEpochToNoon(params.paidDateEpoch);
      final defaultTxNote =
          bill != null ? 'پرداخت ${bill.title}' : 'پرداخت هزینه ثابت';

      await _localDataSource.payOccurrenceAtomic(
        occurrenceId: params.occurrenceId,
        paidAmount: params.paidAmount,
        paidDate: normalizedPaidDate,
        accountId: params.accountId,
        txNote: _trimOrNull(params.note) ?? defaultTxNote,
        categoryId: bill?.categoryId,
        trackingCode: _trimOrNull(params.trackingCode),
        receiptPath: _trimOrNull(params.receiptPath),
        note: _trimOrNull(params.note),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<String?>> rollbackOccurrencePayment(int occurrenceId) async {
    try {
      final receiptPath =
          await _localDataSource.rollbackOccurrencePaymentAtomic(occurrenceId);
      if (receiptPath != null && receiptPath.isNotEmpty) {
        final stillReferenced =
            await _localDataSource.isReceiptPathReferenced(receiptPath);
        if (!stillReferenced) {
          await _imageStorageService?.deleteReceipt(receiptPath);
        }
      }
      return Success(receiptPath);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> skipOccurrence(int occurrenceId, {String? note}) async {
    try {
      await _localDataSource.skipOccurrenceAtomic(
        occurrenceId,
        note: _trimOrNull(note),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> unskipOccurrence(int occurrenceId) async {
    try {
      await _localDataSource.unskipOccurrenceAtomic(occurrenceId);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateOccurrenceExpectedAmount({
    required int occurrenceId,
    required int newExpectedAmount,
    String? note,
  }) async {
    try {
      await _localDataSource.updateOccurrenceAmountAtomic(
        occurrenceId: occurrenceId,
        newExpectedAmount: newExpectedAmount,
        note: _trimOrNull(note),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<ExpenseCategoryEntity>>> getExpenseCategories() async {
    try {
      final cats = await _localDataSource.getExpenseCategories();
      return Success(cats.map((c) => c.toExpenseCategoryEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<PlanAttachmentEntity>>> getBillAttachments(
    int billId,
  ) async {
    try {
      final rows = await _localDataSource.getAttachmentsByBill(billId);
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> addBillAttachment({
    required int billId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) async {
    try {
      final id = await _localDataSource.insertAttachment(
        PlanAttachment(
          billId: billId,
          kind: kind.code,
          title: _trimOrNull(title),
          filePath: filePath,
          createdAt: JalaliDateUtils.nowEpochUtc(),
        ),
      );
      return Success(id);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteBillAttachment(int attachmentId) async {
    try {
      final orphan =
          await _localDataSource.deleteAttachmentAndCollectOrphan(attachmentId);
      if (orphan != null && orphan.isNotEmpty) {
        await _imageStorageService?.deleteReceipt(orphan);
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
