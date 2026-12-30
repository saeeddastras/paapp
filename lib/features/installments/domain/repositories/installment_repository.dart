import 'package:paapp/core/result/result.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';
import 'package:paapp/features/installments/domain/services/jalali_schedule_generator.dart';

class CreateInstallmentPlanParams {
  final InstallmentCategory category;
  final InstallmentSubType? subType;
  final InstallmentPaymentMethod paymentMethod;
  final String title;
  final String providerName;
  final int? personId;
  final int? principalAmount;
  final int? downPayment;
  final int? upfrontFee;
  final double? interestRate;
  final int? disbursementDate;
  final int? defaultAccountId;
  final int totalAmount;
  final int totalCount;
  final int initialPaidCount;
  final GuaranteeType guaranteeType;
  final String? guarantorName;
  final List<PlanGuaranteeEntity> guarantees;
  final String? referenceCode;
  final InstallmentIntervalType intervalType;
  final double? penaltyRate;
  final List<int> reminderDays;
  final String? note;
  final bool depositLoanPrincipalToAccount;
  final int? depositLoanAccountId;
  final bool autoCreateCheques;
  final bool isSayadRegistered;
  final List<GeneratedInstallmentRow> scheduleRows;

  const CreateInstallmentPlanParams({
    required this.category,
    this.subType,
    this.paymentMethod = InstallmentPaymentMethod.manual,
    required this.title,
    required this.providerName,
    this.personId,
    this.principalAmount,
    this.downPayment,
    this.upfrontFee,
    this.interestRate,
    this.disbursementDate,
    this.defaultAccountId,
    required this.totalAmount,
    required this.totalCount,
    this.initialPaidCount = 0,
    this.guaranteeType = GuaranteeType.none,
    this.guarantorName,
    this.guarantees = const [],
    this.referenceCode,
    this.intervalType = InstallmentIntervalType.monthly,
    this.penaltyRate,
    this.reminderDays = const [3, 1, 0],
    this.note,
    this.depositLoanPrincipalToAccount = false,
    this.depositLoanAccountId,
    this.autoCreateCheques = true,
    this.isSayadRegistered = true,
    required this.scheduleRows,
  });
}

class UpdateInstallmentPlanParams {
  final int planId;
  final InstallmentCategory category;
  final InstallmentSubType? subType;
  final InstallmentPaymentMethod paymentMethod;
  final String title;
  final String providerName;
  final int? personId;
  final int? principalAmount;
  final int? downPayment;
  final int? upfrontFee;
  final double? interestRate;
  final int? disbursementDate;
  final int? defaultAccountId;
  final GuaranteeType guaranteeType;
  final String? guarantorName;
  final List<PlanGuaranteeEntity> guarantees;
  final String? referenceCode;
  final double? penaltyRate;
  final List<int> reminderDays;
  final String? note;
  final int? rescheduleFirstOpenDueDateEpoch;

  const UpdateInstallmentPlanParams({
    required this.planId,
    required this.category,
    this.subType,
    required this.paymentMethod,
    required this.title,
    required this.providerName,
    this.personId,
    this.principalAmount,
    this.downPayment,
    this.upfrontFee,
    this.interestRate,
    this.disbursementDate,
    this.defaultAccountId,
    this.guaranteeType = GuaranteeType.none,
    this.guarantorName,
    this.guarantees = const [],
    this.referenceCode,
    this.penaltyRate,
    this.reminderDays = const [3, 1, 0],
    this.note,
    this.rescheduleFirstOpenDueDateEpoch,
  });
}

class PayInstallmentParams {
  final int installmentId;
  final int amount;
  final int paidDateEpoch;
  final int? accountId;
  final String? trackingCode;
  final String? receiptPath;
  final String? note;

  const PayInstallmentParams({
    required this.installmentId,
    required this.amount,
    required this.paidDateEpoch,
    this.accountId,
    this.trackingCode,
    this.receiptPath,
    this.note,
  });
}

class UpdateInstallmentAmountParams {
  final int installmentId;
  final int newAmount;
  final bool applyToFollowingUnpaid;
  final String? chequeSayadiId;
  final String? note;

  const UpdateInstallmentAmountParams({
    required this.installmentId,
    required this.newAmount,
    this.applyToFollowingUnpaid = false,
    this.chequeSayadiId,
    this.note,
  });
}

class EarlySettlePlanParams {
  final int planId;
  final int discountAmount;
  final int paidDateEpoch;
  final int? accountId;
  final String? trackingCode;
  final String? note;

  const EarlySettlePlanParams({
    required this.planId,
    this.discountAmount = 0,
    required this.paidDateEpoch,
    this.accountId,
    this.trackingCode,
    this.note,
  });
}

abstract interface class InstallmentRepository {
  Future<Result<List<InstallmentPlanSummaryEntity>>> getAllPlanSummaries();
  Future<Result<InstallmentPlanSummaryEntity>> getPlanDetail(int planId);
  Future<Result<int>> createPlan(CreateInstallmentPlanParams params);
  Future<Result<void>> updatePlan(InstallmentPlanEntity plan);
  Future<Result<void>> updatePlanMetadata(UpdateInstallmentPlanParams params);
  Future<Result<void>> batchUpdateSayadiIds(
    int planId,
    Map<int, String?> sayadiByInstallmentId,
  );
  Future<Result<void>> setPlanCancelled(int planId, bool cancelled);
  Future<Result<List<String>>> deletePlan(int planId);
  Future<Result<void>> updateInstallmentAmount(
    UpdateInstallmentAmountParams params,
  );
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByInstallment(
    int installmentId,
  );
  Future<Result<List<InstallmentPaymentEntity>>> getPaymentsByPlan(int planId);
  Future<Result<int>> payInstallment(PayInstallmentParams params);
  Future<Result<String?>> rollbackPayment(int paymentId);
  Future<Result<void>> earlySettlePlan(EarlySettlePlanParams params);
  Future<Result<void>> undoEarlySettlement(int planId);
  Future<Result<List<PlanAttachmentEntity>>> getPlanAttachments(int planId);
  Future<Result<int>> addPlanAttachment({
    required int planId,
    required PlanAttachmentKind kind,
    String? title,
    required String filePath,
  });
  Future<Result<void>> deletePlanAttachment(int attachmentId);
}
