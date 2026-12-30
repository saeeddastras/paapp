import 'package:equatable/equatable.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';

class UpcomingInstallmentPreviewEntity extends Equatable {
  final int planId;
  final String planTitle;
  final String providerName;
  final int installmentNumber;
  final int remainingAmount;
  final int dueDateEpoch;
  final InstallmentCategory category;
  final InstallmentPaymentMethod paymentMethod;
  final bool isOverdue;
  final bool isDueToday;
  final int daysOffsetFromToday;

  const UpcomingInstallmentPreviewEntity({
    required this.planId,
    required this.planTitle,
    required this.providerName,
    required this.installmentNumber,
    required this.remainingAmount,
    required this.dueDateEpoch,
    this.category = InstallmentCategory.bankLoan,
    this.paymentMethod = InstallmentPaymentMethod.manual,
    bool? isBankLoan,
    required this.isOverdue,
    required this.isDueToday,
    required this.daysOffsetFromToday,
  });

  bool get isBankLoan => category == InstallmentCategory.bankLoan;

  @override
  List<Object?> get props => [
        planId,
        planTitle,
        providerName,
        installmentNumber,
        remainingAmount,
        dueDateEpoch,
        category,
        paymentMethod,
        isOverdue,
        isDueToday,
        daysOffsetFromToday,
      ];
}

class UpcomingBillPreviewEntity extends Equatable {
  final int billId;
  final int occurrenceId;
  final String billTitle;
  final String periodKey;
  final int expectedAmount;
  final int dueDateEpoch;
  final RecurringBillKind billKind;
  final BillPaymentMethod paymentMethod;
  final bool isVariableAmount;
  final bool isOverdue;
  final bool isDueToday;
  final int daysOffsetFromToday;

  const UpcomingBillPreviewEntity({
    required this.billId,
    required this.occurrenceId,
    required this.billTitle,
    required this.periodKey,
    required this.expectedAmount,
    required this.dueDateEpoch,
    this.billKind = RecurringBillKind.utility,
    this.paymentMethod = BillPaymentMethod.manual,
    this.isVariableAmount = false,
    required this.isOverdue,
    required this.isDueToday,
    required this.daysOffsetFromToday,
  });

  @override
  List<Object?> get props => [
        billId,
        occurrenceId,
        billTitle,
        periodKey,
        expectedAmount,
        dueDateEpoch,
        billKind,
        paymentMethod,
        isVariableAmount,
        isOverdue,
        isDueToday,
        daysOffsetFromToday,
      ];
}

class UpcomingChequePreviewEntity extends Equatable {
  final int chequeId;
  final ChequeType type;
  final String bankName;
  final String? sayadiId;
  final int amount;
  final int dueDateEpoch;
  final bool isSayadRegistered;
  final bool isBounced;
  final bool isLinkedToCommitment;
  final String? note;
  final bool isOverdue;
  final bool isDueToday;
  final int daysOffsetFromToday;

  const UpcomingChequePreviewEntity({
    required this.chequeId,
    required this.type,
    required this.bankName,
    this.sayadiId,
    required this.amount,
    required this.dueDateEpoch,
    this.isSayadRegistered = true,
    this.isBounced = false,
    this.isLinkedToCommitment = false,
    this.note,
    required this.isOverdue,
    required this.isDueToday,
    required this.daysOffsetFromToday,
  });

  @override
  List<Object?> get props => [
        chequeId,
        type,
        bankName,
        sayadiId,
        amount,
        dueDateEpoch,
        isSayadRegistered,
        isBounced,
        isLinkedToCommitment,
        note,
        isOverdue,
        isDueToday,
        daysOffsetFromToday,
      ];
}

class UpcomingPersonDebtPreviewEntity extends Equatable {
  final int entryId;
  final int personId;
  final String personName;
  final String title;
  final int remainingAmount;
  final int dueDateEpoch;
  final bool isOverdue;
  final bool isDueToday;
  final int daysOffsetFromToday;

  const UpcomingPersonDebtPreviewEntity({
    required this.entryId,
    required this.personId,
    required this.personName,
    required this.title,
    required this.remainingAmount,
    required this.dueDateEpoch,
    required this.isOverdue,
    required this.isDueToday,
    required this.daysOffsetFromToday,
  });

  @override
  List<Object?> get props => [
        entryId,
        personId,
        personName,
        title,
        remainingAmount,
        dueDateEpoch,
        isOverdue,
        isDueToday,
        daysOffsetFromToday,
      ];
}

class CategoryDebtSummaryEntity extends Equatable {
  final InstallmentCategory category;
  final int remainingAmount;
  final int activePlanCount;

  const CategoryDebtSummaryEntity({
    required this.category,
    required this.remainingAmount,
    required this.activePlanCount,
  });

  @override
  List<Object?> get props => [category, remainingAmount, activePlanCount];
}

class DashboardSummaryEntity extends Equatable {
  final int totalBalance;
  final int overdueAmount;
  final int overdueCount;
  final int overdueBillsAmount;
  final int overdueBillsCount;
  final int overdueChequesAmount;
  final int overdueChequesCount;
  final int safeToSpend;
  final int monthlyObligations;
  final int monthlyPaidAmount;
  final int monthlyInstallmentsCommitment;
  final int monthlyBillsCommitment;
  final int monthlyChequesCommitment;
  final int monthlyPersonsDebtCommitment;
  final int next7DaysCommitmentsAmount;
  final int next7DaysCommitmentsCount;
  final int activeAccountsCount;
  final int totalAccountsCount;
  final int activePlansCount;
  final int totalRemainingInstallmentsDebt;
  final int totalRemainingInstallmentsCount;
  final int pendingIssuedChequesCount;
  final int pendingIssuedChequesAmount;
  final int pendingReceivedChequesCount;
  final int pendingReceivedChequesAmount;
  final int bouncedChequesCount;
  final int totalReceivableFromPersons;
  final int totalDebtToPersons;
  final List<CategoryDebtSummaryEntity> categoryDebtBreakdown;
  final List<UpcomingInstallmentPreviewEntity> overdueInstallments;
  final List<UpcomingInstallmentPreviewEntity> upcomingInstallments;
  final List<UpcomingBillPreviewEntity> upcomingBills;
  final List<UpcomingChequePreviewEntity> upcomingCheques;
  final List<UpcomingPersonDebtPreviewEntity> upcomingPersonDebts;
  final List<ChequeCoverageEntity> chequeCoverageWarnings;

  const DashboardSummaryEntity({
    required this.totalBalance,
    required this.overdueAmount,
    required this.overdueCount,
    this.overdueBillsAmount = 0,
    this.overdueBillsCount = 0,
    this.overdueChequesAmount = 0,
    this.overdueChequesCount = 0,
    required this.safeToSpend,
    this.monthlyObligations = 0,
    this.monthlyPaidAmount = 0,
    this.monthlyInstallmentsCommitment = 0,
    this.monthlyBillsCommitment = 0,
    this.monthlyChequesCommitment = 0,
    this.monthlyPersonsDebtCommitment = 0,
    this.next7DaysCommitmentsAmount = 0,
    this.next7DaysCommitmentsCount = 0,
    this.activeAccountsCount = 0,
    this.totalAccountsCount = 0,
    this.activePlansCount = 0,
    this.totalRemainingInstallmentsDebt = 0,
    this.totalRemainingInstallmentsCount = 0,
    this.pendingIssuedChequesCount = 0,
    this.pendingIssuedChequesAmount = 0,
    this.pendingReceivedChequesCount = 0,
    this.pendingReceivedChequesAmount = 0,
    this.bouncedChequesCount = 0,
    this.totalReceivableFromPersons = 0,
    this.totalDebtToPersons = 0,
    this.categoryDebtBreakdown = const [],
    this.overdueInstallments = const [],
    this.upcomingInstallments = const [],
    this.upcomingBills = const [],
    this.upcomingCheques = const [],
    this.upcomingPersonDebts = const [],
    this.chequeCoverageWarnings = const [],
  });

  const DashboardSummaryEntity.empty()
      : totalBalance = 0,
        overdueAmount = 0,
        overdueCount = 0,
        overdueBillsAmount = 0,
        overdueBillsCount = 0,
        overdueChequesAmount = 0,
        overdueChequesCount = 0,
        safeToSpend = 0,
        monthlyObligations = 0,
        monthlyPaidAmount = 0,
        monthlyInstallmentsCommitment = 0,
        monthlyBillsCommitment = 0,
        monthlyChequesCommitment = 0,
        monthlyPersonsDebtCommitment = 0,
        next7DaysCommitmentsAmount = 0,
        next7DaysCommitmentsCount = 0,
        activeAccountsCount = 0,
        totalAccountsCount = 0,
        activePlansCount = 0,
        totalRemainingInstallmentsDebt = 0,
        totalRemainingInstallmentsCount = 0,
        pendingIssuedChequesCount = 0,
        pendingIssuedChequesAmount = 0,
        pendingReceivedChequesCount = 0,
        pendingReceivedChequesAmount = 0,
        bouncedChequesCount = 0,
        totalReceivableFromPersons = 0,
        totalDebtToPersons = 0,
        categoryDebtBreakdown = const [],
        overdueInstallments = const [],
        upcomingInstallments = const [],
        upcomingBills = const [],
        upcomingCheques = const [],
        upcomingPersonDebts = const [],
        chequeCoverageWarnings = const [];

  int get totalOverdueCount =>
      overdueCount + overdueBillsCount + overdueChequesCount;

  int get totalOverdueAmount =>
      overdueAmount + overdueBillsAmount + overdueChequesAmount;

  int get monthlyTotalScheduled => monthlyPaidAmount + monthlyObligations;

  double get monthlyProgressRatio => monthlyTotalScheduled <= 0
      ? 0.0
      : (monthlyPaidAmount / monthlyTotalScheduled).clamp(0.0, 1.0);

  int get totalCommitmentsPortfolio =>
      totalRemainingInstallmentsDebt +
      pendingIssuedChequesAmount +
      totalDebtToPersons;

  int get netFinancialPosition =>
      totalBalance +
      totalReceivableFromPersons +
      pendingReceivedChequesAmount -
      totalCommitmentsPortfolio;

  @override
  List<Object?> get props => [
        totalBalance,
        overdueAmount,
        overdueCount,
        overdueBillsAmount,
        overdueBillsCount,
        overdueChequesAmount,
        overdueChequesCount,
        safeToSpend,
        monthlyObligations,
        monthlyPaidAmount,
        monthlyInstallmentsCommitment,
        monthlyBillsCommitment,
        monthlyChequesCommitment,
        monthlyPersonsDebtCommitment,
        next7DaysCommitmentsAmount,
        next7DaysCommitmentsCount,
        activeAccountsCount,
        totalAccountsCount,
        activePlansCount,
        totalRemainingInstallmentsDebt,
        totalRemainingInstallmentsCount,
        pendingIssuedChequesCount,
        pendingIssuedChequesAmount,
        pendingReceivedChequesCount,
        pendingReceivedChequesAmount,
        bouncedChequesCount,
        totalReceivableFromPersons,
        totalDebtToPersons,
        categoryDebtBreakdown,
        overdueInstallments,
        upcomingInstallments,
        upcomingBills,
        upcomingCheques,
        upcomingPersonDebts,
        chequeCoverageWarnings,
      ];
}
