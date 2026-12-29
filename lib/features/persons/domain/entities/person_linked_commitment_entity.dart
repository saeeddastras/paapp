import 'package:equatable/equatable.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';

class PersonLinkedInstallmentPlanEntity extends Equatable {
  final int planId;
  final String title;
  final String providerName;
  final InstallmentCategory category;
  final int remainingAmount;
  final int unpaidCount;
  final int totalCount;
  final bool isCompleted;
  final bool isCancelled;

  const PersonLinkedInstallmentPlanEntity({
    required this.planId,
    required this.title,
    required this.providerName,
    required this.category,
    required this.remainingAmount,
    required this.unpaidCount,
    required this.totalCount,
    required this.isCompleted,
    required this.isCancelled,
  });

  @override
  List<Object?> get props => [
        planId,
        title,
        providerName,
        category,
        remainingAmount,
        unpaidCount,
        totalCount,
        isCompleted,
        isCancelled,
      ];
}

class PersonLinkedRecurringBillEntity extends Equatable {
  final int billId;
  final String title;
  final RecurringBillKind billKind;
  final BillingCycle billingCycle;
  final int defaultAmount;
  final bool isActive;
  final int pendingCount;
  final int paidCount;

  const PersonLinkedRecurringBillEntity({
    required this.billId,
    required this.title,
    required this.billKind,
    required this.billingCycle,
    required this.defaultAmount,
    required this.isActive,
    required this.pendingCount,
    required this.paidCount,
  });

  @override
  List<Object?> get props => [
        billId,
        title,
        billKind,
        billingCycle,
        defaultAmount,
        isActive,
        pendingCount,
        paidCount,
      ];
}

class PersonLinkedChequeEntity extends Equatable {
  final int chequeId;
  final ChequeType type;
  final String bankName;
  final int amount;
  final int dueDate;
  final ChequeStatus status;
  final String? sayadiId;

  const PersonLinkedChequeEntity({
    required this.chequeId,
    required this.type,
    required this.bankName,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.sayadiId,
  });

  @override
  List<Object?> get props => [
        chequeId,
        type,
        bankName,
        amount,
        dueDate,
        status,
        sayadiId,
      ];
}
