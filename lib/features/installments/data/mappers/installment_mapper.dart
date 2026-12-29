import 'dart:convert';

import 'package:paapp/features/installments/data/models/installment.dart';
import 'package:paapp/features/installments/data/models/installment_payment.dart';
import 'package:paapp/features/installments/data/models/installment_plan.dart';
import 'package:paapp/features/installments/data/models/plan_attachment.dart';
import 'package:paapp/features/installments/data/models/plan_guarantee.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';

extension PlanGuaranteeMapper on PlanGuarantee {
  PlanGuaranteeEntity toEntity() {
    return PlanGuaranteeEntity(
      id: id,
      planId: planId,
      guaranteeType: GuaranteeType.fromCode(guaranteeType),
      name: name,
      phone: phone,
      amount: amount,
      sayadiId: sayadiId,
      note: note,
    );
  }
}

extension PlanGuaranteeEntityMapper on PlanGuaranteeEntity {
  PlanGuarantee toModel({required int planId}) {
    return PlanGuarantee(
      id: id,
      planId: planId,
      guaranteeType: guaranteeType.code,
      name: name,
      phone: phone,
      amount: amount,
      sayadiId: sayadiId,
      note: note,
    );
  }
}

extension InstallmentPlanMapper on InstallmentPlan {
  InstallmentPlanEntity toEntity({
    List<PlanGuaranteeEntity> guarantees = const [],
  }) {
    final resolvedSubType = InstallmentSubType.tryFromCode(subType) ??
        (category == 'HOME_FUND' ? InstallmentSubType.homeFund : null);
    final resolvedStatus = InstallmentPlanStatus.fromCode(status);

    return InstallmentPlanEntity(
      id: id,
      category: InstallmentCategory.fromCode(category),
      subType: resolvedSubType,
      paymentMethod: InstallmentPaymentMethod.fromCode(paymentMethod),
      title: title,
      providerName: providerName,
      personId: personId,
      principalAmount: principalAmount,
      downPayment: downPayment,
      upfrontFee: upfrontFee,
      interestRate: interestRate,
      disbursementDate: disbursementDate,
      defaultAccountId: defaultAccountId,
      loanTxId: loanTxId,
      totalAmount: totalAmount,
      totalCount: totalCount,
      guaranteeType: GuaranteeType.fromCode(guaranteeType),
      guarantorName: guarantorName,
      guarantees: guarantees,
      referenceCode: referenceCode,
      intervalType: InstallmentIntervalType.fromCode(intervalType),
      penaltyRate: penaltyRate,
      reminderDays: _parseReminderDays(reminderDaysJson),
      isCompleted: isCompleted,
      status: isCompleted && resolvedStatus == InstallmentPlanStatus.active
          ? InstallmentPlanStatus.completed
          : resolvedStatus,
      note: note,
      createdAt: createdAt,
    );
  }
}

extension InstallmentPlanEntityMapper on InstallmentPlanEntity {
  InstallmentPlan toModel() {
    return InstallmentPlan(
      id: id,
      category: category.code,
      subType: subType?.code,
      paymentMethod: paymentMethod.code,
      title: title,
      providerName: providerName,
      personId: personId,
      principalAmount: principalAmount,
      downPayment: downPayment,
      upfrontFee: upfrontFee,
      interestRate: interestRate,
      disbursementDate: disbursementDate,
      defaultAccountId: defaultAccountId,
      loanTxId: loanTxId,
      totalAmount: totalAmount,
      totalCount: totalCount,
      guaranteeType: guaranteeType.code,
      guarantorName: guarantorName,
      referenceCode: referenceCode,
      intervalType: intervalType.code,
      penaltyRate: penaltyRate,
      reminderDaysJson: jsonEncode(reminderDays),
      isCompleted: isCompleted,
      status: status.code,
      note: note,
      createdAt: createdAt,
    );
  }
}

extension InstallmentMapper on Installment {
  InstallmentEntity toEntity() {
    return InstallmentEntity(
      id: id,
      planId: planId,
      installmentNumber: installmentNumber,
      amount: amount,
      paidAmount: paidAmount,
      waivedAmount: waivedAmount,
      dueDate: dueDate,
      chequeSayadiId: chequeSayadiId,
      note: note,
    );
  }
}

extension InstallmentEntityMapper on InstallmentEntity {
  Installment toModel() {
    return Installment(
      id: id,
      planId: planId,
      installmentNumber: installmentNumber,
      amount: amount,
      paidAmount: paidAmount,
      waivedAmount: waivedAmount,
      dueDate: dueDate,
      chequeSayadiId: chequeSayadiId,
      note: note,
    );
  }
}

extension InstallmentPaymentMapper on InstallmentPayment {
  InstallmentPaymentEntity toEntity() {
    return InstallmentPaymentEntity(
      id: id,
      installmentId: installmentId,
      amount: amount,
      paidDate: paidDate,
      isEarlySettlement: isEarlySettlement,
      trackingCode: trackingCode,
      receiptPath: receiptPath,
      linkedAccountTxId: linkedAccountTxId,
      note: note,
      createdAt: createdAt,
    );
  }
}

extension PlanAttachmentMapper on PlanAttachment {
  PlanAttachmentEntity toEntity() {
    return PlanAttachmentEntity(
      id: id,
      planId: planId,
      billId: billId,
      kind: PlanAttachmentKind.fromCode(kind),
      title: title,
      filePath: filePath,
      createdAt: createdAt,
    );
  }
}

extension PlanAttachmentEntityMapper on PlanAttachmentEntity {
  PlanAttachment toModel() {
    return PlanAttachment(
      id: id,
      planId: planId,
      billId: billId,
      kind: kind.code,
      title: title,
      filePath: filePath,
      createdAt: createdAt,
    );
  }
}

List<int> _parseReminderDays(String rawJson) {
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is List) {
      return decoded.whereType<num>().map((e) => e.toInt()).toList();
    }
  } catch (_) {
    // Fallback below.
  }
  return const [3, 1, 0];
}
