import 'dart:convert';

import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/data/datasources/installment_local_datasource.dart';
import 'package:paapp/features/installments/data/mappers/installment_mapper.dart';
import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';

class InstallmentRepositoryImpl implements InstallmentRepository {
  final InstallmentLocalDataSource _localDataSource;
  final ImageStorageService? _imageStorageService;

  const InstallmentRepositoryImpl(
    this._localDataSource, {
    ImageStorageService? imageStorageService,
  }) : _imageStorageService = imageStorageService;

  @override
  Future<Result<List<InstallmentPlanSummaryEntity>>>
      getAllPlanSummaries() async {
    try {
      final plans = await _localDataSource.getAllPlans();
      final allInstallments = await _localDataSource.getAllInstallments();
      final allGuarantees = await _localDataSource.getAllGuarantees();

      final groupedInstallments = <int, List<Installment>>{};
      for (final row in allInstallments) {
        groupedInstallments.putIfAbsent(row.planId, () => []).add(row);
      }

      final groupedGuarantees = <int, List<PlanGuarantee>>{};
      for (final g in allGuarantees) {
        groupedGuarantees.putIfAbsent(g.planId, () => []).add(g);
      }

      final summaries = <InstallmentPlanSummaryEntity>[];
      for (final plan in plans) {
        final planId = plan.id;
        final rows = planId != null
            ? (groupedInstallments[planId] ?? const [])
            : const <Installment>[];
        final guarantees = planId != null
            ? (groupedGuarantees[planId] ?? const [])
            : const <PlanGuarantee>[];
        final payments = planId != null
            ? await _localDataSource.getPaymentsByPlan(planId)
            : const [];
        final hasEarly = payments.any((p) => p.isEarlySettlement);
        final receiptCount = payments
            .where((p) => p.receiptPath != null && p.receiptPath!.isNotEmpty)
            .length;
        summaries.add(
          InstallmentPlanSummaryEntity(
            plan: plan.toEntity(
              guarantees: guarantees.map((g) => g.toEntity()).toList(),
            ),
            installments: rows.map((r) => r.toEntity()).toList(),
            hasEarlySettlement: hasEarly,
            receiptCount: receiptCount,
          ),
        );
      }
      return Success(summaries);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<InstallmentPlanSummaryEntity>> getPlanDetail(int planId) async {
    try {
      final plan = await _localDataSource.getPlanById(planId);
      if (plan == null) {
        return const Err(DatabaseFailure('طرح قسطی مورد نظر یافت نشد'));
      }
      final rows = await _localDataSource.getInstallmentsByPlan(planId);
      final guarantees = await _localDataSource.getGuaranteesByPlan(planId);
      final payments = await _localDataSource.getPaymentsByPlan(planId);
      final hasEarly = payments.any((p) => p.isEarlySettlement);
      final receiptCount = payments
          .where((p) => p.receiptPath != null && p.receiptPath!.isNotEmpty)
          .length;
      return Success(
        InstallmentPlanSummaryEntity(
          plan: plan.toEntity(
            guarantees: guarantees.map((g) => g.toEntity()).toList(),
          ),
          installments: rows.map((r) => r.toEntity()).toList(),
          hasEarlySettlement: hasEarly,
          receiptCount: receiptCount,
        ),
      );
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> createPlan(CreateInstallmentPlanParams params) async {
    try {
      final now = JalaliDateUtils.nowEpochUtc();
      final isCompleted = params.initialPaidCount >= params.totalCount;
      final planModel = InstallmentPlan(
        category: params.category.code,
        subType: params.subType?.code,
        paymentMethod: params.paymentMethod.code,
        title: params.title.trim(),
        providerName: params.providerName.trim(),
        personId: params.personId,
        principalAmount: params.principalAmount,
        downPayment: params.downPayment,
        upfrontFee: params.upfrontFee,
        interestRate: params.interestRate,
        disbursementDate: params.disbursementDate,
        defaultAccountId: params.defaultAccountId,
        totalAmount: params.totalAmount,
        totalCount: params.totalCount,
        guaranteeType: params.guaranteeType.code,
        guarantorName: params.guarantorName?.trim().isEmpty ?? true
            ? null
            : params.guarantorName?.trim(),
        referenceCode: params.referenceCode?.trim().isEmpty ?? true
            ? null
            : params.referenceCode?.trim(),
        intervalType: params.intervalType.code,
        penaltyRate: params.penaltyRate,
        reminderDaysJson: jsonEncode(params.reminderDays),
        isCompleted: isCompleted,
        status: isCompleted
            ? InstallmentPlanStatus.completed.code
            : InstallmentPlanStatus.active.code,
        note: params.note?.trim().isEmpty ?? true ? null : params.note?.trim(),
        createdAt: now,
      );

      final depositAccountId = params.depositLoanPrincipalToAccount
          ? (params.depositLoanAccountId ?? params.defaultAccountId)
          : null;
      final planId = await _localDataSource.createPlanWithInstallments(
        planModel,
        (createdPlanId) => params.scheduleRows
            .map(
              (row) => Installment(
                planId: createdPlanId,
                installmentNumber: row.installmentNumber,
                amount: row.amount,
                paidAmount: row.isInitiallyPaid ? row.amount : 0,
                dueDate: row.dueDateEpoch,
                chequeSayadiId: row.chequeSayadiId,
              ),
            )
            .toList(),
        createdAt: now,
        buildGuarantees: (createdPlanId) => params.guarantees
            .map((g) => g.toModel(planId: createdPlanId))
            .toList(),
        depositLoanToAccountId: depositAccountId,
        loanTxNote: 'واریز اصل ${params.title.trim()}',
        autoCreateCheques:
            params.paymentMethod.isCheque && params.autoCreateCheques,
        isSayadRegistered: params.isSayadRegistered,
        chequeAccountId: params.defaultAccountId,
      );
      return Success(planId);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updatePlan(InstallmentPlanEntity plan) async {
    try {
      await _localDataSource.updatePlan(plan.toModel());
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updatePlanMetadata(
    UpdateInstallmentPlanParams params,
  ) async {
    try {
      final existing = await _localDataSource.getPlanById(params.planId);
      if (existing == null) {
        return const Err(DatabaseFailure('طرح قسطی مورد نظر یافت نشد'));
      }
      final updatedModel = InstallmentPlan(
        id: existing.id,
        category: params.category.code,
        subType: params.subType?.code,
        paymentMethod: params.paymentMethod.code,
        title: params.title.trim(),
        providerName: params.providerName.trim(),
        personId: params.personId,
        principalAmount: params.principalAmount,
        downPayment: params.downPayment,
        upfrontFee: params.upfrontFee,
        interestRate: params.interestRate,
        disbursementDate: params.disbursementDate,
        defaultAccountId: params.defaultAccountId,
        loanTxId: existing.loanTxId,
        totalAmount: existing.totalAmount,
        totalCount: existing.totalCount,
        guaranteeType: params.guaranteeType.code,
        guarantorName: params.guarantorName?.trim().isEmpty ?? true
            ? null
            : params.guarantorName?.trim(),
        referenceCode: params.referenceCode?.trim().isEmpty ?? true
            ? null
            : params.referenceCode?.trim(),
        intervalType: existing.intervalType,
        penaltyRate: params.penaltyRate,
        reminderDaysJson: jsonEncode(params.reminderDays),
        isCompleted: existing.isCompleted,
        status: existing.status,
        note: params.note?.trim().isEmpty ?? true ? null : params.note?.trim(),
        createdAt: existing.createdAt,
      );
      final guaranteeModels = params.guarantees
          .map((g) => g.toModel(planId: params.planId))
          .toList();

      final updatedDueDates = <int, int>{};
      if (params.rescheduleFirstOpenDueDateEpoch != null) {
        final existingRows =
            await _localDataSource.getInstallmentsByPlan(params.planId);
        final openRows = existingRows
            .where(
              (r) => r.id != null && (r.paidAmount + r.waivedAmount) < r.amount,
            )
            .toList()
          ..sort((a, b) => a.installmentNumber.compareTo(b.installmentNumber));

        if (openRows.isNotEmpty) {
          final originalAnchor = JalaliDateUtils.jalaliFromEpoch(
            openRows.first.dueDate,
          );
          final newAnchor = JalaliDateUtils.jalaliFromEpoch(
            params.rescheduleFirstOpenDueDateEpoch!,
          );
          if (JalaliDateUtils.compareJalaliDay(originalAnchor, newAnchor) !=
              0) {
            final interval = InstallmentIntervalType.fromCode(
              existing.intervalType,
            );
            final dayDelta = JalaliDateUtils.daysBetweenJalali(
              originalAnchor,
              newAnchor,
            );
            for (var i = 0; i < openRows.length; i++) {
              final row = openRows[i];
              final nextDue = switch (interval) {
                InstallmentIntervalType.monthly =>
                  JalaliDateUtils.addMonthsWithClamping(
                    newAnchor,
                    i,
                    preferredDay: newAnchor.day,
                  ),
                InstallmentIntervalType.bimonthly =>
                  JalaliDateUtils.addMonthsWithClamping(
                    newAnchor,
                    i * 2,
                    preferredDay: newAnchor.day,
                  ),
                InstallmentIntervalType.custom => JalaliDateUtils.addDays(
                    JalaliDateUtils.jalaliFromEpoch(row.dueDate),
                    dayDelta,
                  ),
              };
              updatedDueDates[row.id!] =
                  JalaliDateUtils.epochFromJalali(nextDue);
            }
          }
        }
      }

      await _localDataSource.updatePlanMetadataAtomic(
        updatedModel,
        guaranteeModels,
        updatedDueDatesByInstallmentId: updatedDueDates,
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> batchUpdateSayadiIds(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  ) async {
    try {
      final existingRows =
          await _localDataSource.getInstallmentsByPlan(planId);
      final mergedSayadi = <String?>[];
      for (final row in existingRows) {
        final id = row.id;
        if (id != null && sayadiByInstallmentId.containsKey(id)) {
          mergedSayadi.add(sayadiByInstallmentId[id]);
        } else {
          mergedSayadi.add(row.chequeSayadiId);
        }
      }
      final err = InstallmentPlanSanitizer.validateSayadiList(mergedSayadi);
      if (err != null) {
        return Err(ValidationFailure(err));
      }

      await _localDataSource.batchUpdateSayadiIdsAtomic(
        planId,
        sayadiByInstallmentId,
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> setPlanCancelled(int planId, bool cancelled) async {
    try {
      await _localDataSource.setPlanCancelledAtomic(planId, cancelled);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<String>>> deletePlan(int planId) async {
    try {
      final orphanPaths =
          await _localDataSource.deletePlanAndCollectOrphanReceipts(planId);
      for (final path in orphanPaths) {
        await _imageStorageService?.deleteReceipt(path);
      }
      return Success(orphanPaths);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> updateInstallmentAmount(
    UpdateInstallmentAmountParams params,
  ) async {
    try {
      await _localDataSource.updateInstallmentAmount(
        installmentId: params.installmentId,
        newAmount: params.newAmount,
        applyToFollowingUnpaid: params.applyToFollowingUnpaid,
        chequeSayadiId: params.chequeSayadiId,
        note: params.note,
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByInstallment(
    int installmentId,
  ) async {
    try {
      final rows = await _localDataSource.getPaymentsByInstallment(
        installmentId,
      );
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByPlan(
    int planId,
  ) async {
    try {
      final rows = await _localDataSource.getPaymentsByPlan(planId);
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> payInstallment(PayInstallmentParams params) async {
    try {
      final normalizedDate =
          JalaliDateUtils.normalizeEpochToNoon(params.paidDateEpoch);
      final paymentId = await _localDataSource.payInstallmentAtomic(
        installmentId: params.installmentId,
        amount: params.amount,
        paidDate: normalizedDate,
        accountId: params.accountId,
        txNote: params.note ?? 'پرداخت قسط',
        trackingCode: params.trackingCode,
        receiptPath: params.receiptPath,
        note: params.note,
        createdAt: JalaliDateUtils.nowEpochUtc(),
      );
      return Success(paymentId);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<String?>> rollbackPayment(int paymentId) async {
    try {
      final receiptPath =
          await _localDataSource.rollbackPaymentAtomic(paymentId);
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
  Future<Result<void>> earlySettlePlan(EarlySettlePlanParams params) async {
    try {
      final normalizedDate =
          JalaliDateUtils.normalizeEpochToNoon(params.paidDateEpoch);
      await _localDataSource.earlySettlePlanAtomic(
        planId: params.planId,
        discountAmount: params.discountAmount,
        paidDate: normalizedDate,
        accountId: params.accountId,
        txNote: params.note ?? 'تسویه زودهنگام طرح قسطی',
        trackingCode: params.trackingCode,
        note: params.note,
        createdAt: JalaliDateUtils.nowEpochUtc(),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> undoEarlySettlement(int planId) async {
    try {
      await _localDataSource.undoEarlySettlementAtomic(planId);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<List<PlanAttachmentEntity>>> getPlanAttachments(
    int planId,
  ) async {
    try {
      final rows = await _localDataSource.getAttachmentsByPlan(planId);
      return Success(rows.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Err(DatabaseFailure(e.toString()));
    }
  }

  @override
  Future<Result<int>> addPlanAttachment({
    required int planId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  }) async {
    try {
      final cleanTitle = title?.trim();
      final id = await _localDataSource.insertAttachment(
        PlanAttachment(
          planId: planId,
          kind: kind.code,
          title: (cleanTitle == null || cleanTitle.isEmpty) ? null : cleanTitle,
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
  Future<Result<void>> deletePlanAttachment(int attachmentId) async {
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
}
