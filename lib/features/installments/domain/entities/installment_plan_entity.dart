import 'package:equatable/equatable.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';

class InstallmentPlanEntity extends Equatable {
  final int? id;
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
  final int? loanTxId;
  final int totalAmount;
  final int totalCount;
  final GuaranteeType guaranteeType;
  final String? guarantorName;
  final List<PlanGuaranteeEntity> guarantees;
  final String? referenceCode;
  final InstallmentIntervalType intervalType;
  final double? penaltyRate;
  final List<int> reminderDays;
  final bool isCompleted;
  final InstallmentPlanStatus status;
  final String? note;
  final int createdAt;

  const InstallmentPlanEntity({
    this.id,
    this.category = InstallmentCategory.bankLoan,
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
    this.loanTxId,
    required this.totalAmount,
    required this.totalCount,
    this.guaranteeType = GuaranteeType.none,
    this.guarantorName,
    this.guarantees = const [],
    this.referenceCode,
    this.intervalType = InstallmentIntervalType.monthly,
    this.penaltyRate,
    this.reminderDays = const [3, 1, 0],
    this.isCompleted = false,
    this.status = InstallmentPlanStatus.active,
    this.note,
    required this.createdAt,
  });

  InstallmentSubType get effectiveSubType =>
      (subType != null && subType!.parentCategory == category)
          ? subType!
          : category.defaultSubType;

  bool get isBankLoan => category == InstallmentCategory.bankLoan;

  bool get isNonBank => category == InstallmentCategory.personalInstallment;

  bool get isStoreBnpl => category == InstallmentCategory.storeBnpl;

  bool get isHomeFund => effectiveSubType == InstallmentSubType.homeFund;

  bool get isChequeBased => paymentMethod == InstallmentPaymentMethod.cheque;

  bool get isSalaryDeduction =>
      paymentMethod == InstallmentPaymentMethod.salaryDeduction;

  bool get isCancelled => status == InstallmentPlanStatus.cancelled;

  bool get hasLoanDeposit => loanTxId != null;

  bool get effectiveSupportsReferenceCode =>
      subType?.supportsReferenceCode ?? category.supportsReferenceCode;

  String get effectiveReferenceCodeLabel =>
      subType?.referenceCodeLabel ?? 'شماره قرارداد / تسهیلات';

  bool get effectiveSupportsGuarantee =>
      subType?.supportsGuarantee ?? category.supportsGuarantee;

  bool get effectiveSupportsPenalty =>
      subType?.supportsPenalty ?? category.supportsPenalty;

  bool get effectiveSupportsInterestRate =>
      subType?.supportsInterestRate ?? category.supportsInterestRate;

  bool get effectiveSupportsDownPayment =>
      subType?.supportsDownPayment ?? category.supportsDownPayment;

  bool get effectiveSupportsUpfrontFee =>
      subType?.supportsUpfrontFee ?? category.supportsUpfrontFee;

  bool get effectiveSupportsPerson =>
      subType?.supportsPerson ?? category.supportsPerson;

  int get totalWithDownPayment => totalAmount + (downPayment ?? 0);

  /// Real financing cost = (total installments + down payment + upfront fee) - principal.
  int? get realFinancingCost {
    final principal = principalAmount;
    if (principal == null || principal <= 0) return null;
    return (totalAmount + (downPayment ?? 0) + (upfrontFee ?? 0)) - principal;
  }

  double? get financingCostPercent {
    final cost = realFinancingCost;
    final principal = principalAmount;
    if (cost == null || principal == null || principal <= 0) return null;
    return (cost / principal) * 100.0;
  }

  List<PlanGuaranteeEntity> get effectiveGuarantees {
    if (guarantees.isNotEmpty) return guarantees;
    if (guaranteeType != GuaranteeType.none) {
      return [
        PlanGuaranteeEntity(
          planId: id,
          guaranteeType: guaranteeType,
          name: guarantorName,
        ),
      ];
    }
    return const [];
  }

  InstallmentPlanEntity copyWith({
    int? id,
    InstallmentCategory? category,
    InstallmentSubType? subType,
    bool clearSubType = false,
    InstallmentPaymentMethod? paymentMethod,
    String? title,
    String? providerName,
    int? personId,
    bool clearPersonId = false,
    int? principalAmount,
    bool clearPrincipalAmount = false,
    int? downPayment,
    bool clearDownPayment = false,
    int? upfrontFee,
    bool clearUpfrontFee = false,
    double? interestRate,
    bool clearInterestRate = false,
    int? disbursementDate,
    bool clearDisbursementDate = false,
    int? defaultAccountId,
    bool clearDefaultAccountId = false,
    int? loanTxId,
    bool clearLoanTxId = false,
    int? totalAmount,
    int? totalCount,
    GuaranteeType? guaranteeType,
    String? guarantorName,
    List<PlanGuaranteeEntity>? guarantees,
    String? referenceCode,
    bool clearReferenceCode = false,
    InstallmentIntervalType? intervalType,
    double? penaltyRate,
    bool clearPenaltyRate = false,
    List<int>? reminderDays,
    bool? isCompleted,
    InstallmentPlanStatus? status,
    String? note,
    bool clearNote = false,
    int? createdAt,
  }) {
    return InstallmentPlanEntity(
      id: id ?? this.id,
      category: category ?? this.category,
      subType: clearSubType ? null : (subType ?? this.subType),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      title: title ?? this.title,
      providerName: providerName ?? this.providerName,
      personId: clearPersonId ? null : (personId ?? this.personId),
      principalAmount: clearPrincipalAmount
          ? null
          : (principalAmount ?? this.principalAmount),
      downPayment: clearDownPayment ? null : (downPayment ?? this.downPayment),
      upfrontFee: clearUpfrontFee ? null : (upfrontFee ?? this.upfrontFee),
      interestRate:
          clearInterestRate ? null : (interestRate ?? this.interestRate),
      disbursementDate: clearDisbursementDate
          ? null
          : (disbursementDate ?? this.disbursementDate),
      defaultAccountId: clearDefaultAccountId
          ? null
          : (defaultAccountId ?? this.defaultAccountId),
      loanTxId: clearLoanTxId ? null : (loanTxId ?? this.loanTxId),
      totalAmount: totalAmount ?? this.totalAmount,
      totalCount: totalCount ?? this.totalCount,
      guaranteeType: guaranteeType ?? this.guaranteeType,
      guarantorName: guarantorName ?? this.guarantorName,
      guarantees: guarantees ?? this.guarantees,
      referenceCode:
          clearReferenceCode ? null : (referenceCode ?? this.referenceCode),
      intervalType: intervalType ?? this.intervalType,
      penaltyRate: clearPenaltyRate ? null : (penaltyRate ?? this.penaltyRate),
      reminderDays: reminderDays ?? this.reminderDays,
      isCompleted: isCompleted ?? this.isCompleted,
      status: status ?? this.status,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        category,
        subType,
        paymentMethod,
        title,
        providerName,
        personId,
        principalAmount,
        downPayment,
        upfrontFee,
        interestRate,
        disbursementDate,
        defaultAccountId,
        loanTxId,
        totalAmount,
        totalCount,
        guaranteeType,
        guarantorName,
        guarantees,
        referenceCode,
        intervalType,
        penaltyRate,
        reminderDays,
        isCompleted,
        status,
        note,
        createdAt,
      ];
}
