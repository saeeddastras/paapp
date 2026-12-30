import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';
import 'package:paapp/features/installments/domain/repositories/installment_repository.dart';

abstract final class InstallmentPlanSanitizer {
  static final RegExp _sayadiRegex = RegExp(r'^\d{16}$');

  static String? normalizeSayadiId(String? raw) {
    if (raw == null) return null;
    final ascii = CurrencyFormatter.toEnglishDigits(raw)
        .replaceAll(RegExp(r'[\s\-_]'), '')
        .trim();
    return ascii.isEmpty ? null : ascii;
  }

  static bool isValidSayadiId(String normalized) =>
      _sayadiRegex.hasMatch(normalized);

  static String? validateSayadiList(Iterable<String?> rawIds) {
    final seen = <String>{};
    for (final raw in rawIds) {
      final normalized = normalizeSayadiId(raw);
      if (normalized == null) continue;
      if (!isValidSayadiId(normalized)) {
        return 'شناسه صیادی باید دقیقاً ۱۶ رقم باشد';
      }
      if (!seen.add(normalized)) {
        return 'شناسه صیادی تکراری در لیست چک‌ها وجود دارد';
      }
    }
    return null;
  }

  static InstallmentSubType resolveSubType(
    InstallmentCategory category,
    InstallmentSubType? subType,
  ) {
    if (subType != null && subType.parentCategory == category) {
      return subType;
    }
    return category.defaultSubType;
  }

  static List<PlanGuaranteeEntity> resolveGuarantees({
    required bool supportsGuarantee,
    required GuaranteeType legacyType,
    required String? legacyGuarantorName,
    required List<PlanGuaranteeEntity> guarantees,
  }) {
    if (!supportsGuarantee) return const [];

    if (guarantees.isNotEmpty) {
      return guarantees
          .where((g) => g.guaranteeType != GuaranteeType.none)
          .map(
            (g) => g.copyWith(
              name: g.name?.trim().isEmpty ?? true ? null : g.name?.trim(),
              phone: g.phone?.trim().isEmpty ?? true ? null : g.phone?.trim(),
              sayadiId: normalizeSayadiId(g.sayadiId),
              note: g.note?.trim().isEmpty ?? true ? null : g.note?.trim(),
            ),
          )
          .toList(growable: false);
    }

    if (legacyType != GuaranteeType.none) {
      return [
        PlanGuaranteeEntity(
          guaranteeType: legacyType,
          name: legacyGuarantorName?.trim().isEmpty ?? true
              ? null
              : legacyGuarantorName?.trim(),
        ),
      ];
    }

    return const [];
  }

  static CreateInstallmentPlanParams sanitizeCreateParams(
    CreateInstallmentPlanParams params,
  ) {
    final sub = resolveSubType(params.category, params.subType);
    final sanitizedGuarantees = resolveGuarantees(
      supportsGuarantee: sub.supportsGuarantee,
      legacyType: params.guaranteeType,
      legacyGuarantorName: params.guarantorName,
      guarantees: params.guarantees,
    );

    final primaryGuarantee =
        sanitizedGuarantees.isNotEmpty ? sanitizedGuarantees.first : null;

    final sanitizedRows = params.scheduleRows.map((row) {
      if (!params.paymentMethod.isCheque) {
        return row.copyWith(clearChequeSayadiId: true);
      }
      final normalized = normalizeSayadiId(row.chequeSayadiId);
      return normalized == null
          ? row.copyWith(clearChequeSayadiId: true)
          : row.copyWith(chequeSayadiId: normalized);
    }).toList(growable: false);

    return CreateInstallmentPlanParams(
      category: params.category,
      subType: sub,
      paymentMethod: params.paymentMethod,
      title: params.title.trim(),
      providerName: params.providerName.trim(),
      personId: sub.supportsPerson ? params.personId : null,
      principalAmount:
          (params.principalAmount != null && params.principalAmount! > 0)
              ? params.principalAmount
              : null,
      downPayment:
          (sub.supportsDownPayment &&
                  params.downPayment != null &&
                  params.downPayment! > 0)
              ? params.downPayment
              : null,
      upfrontFee:
          (sub.supportsUpfrontFee &&
                  params.upfrontFee != null &&
                  params.upfrontFee! > 0)
              ? params.upfrontFee
              : null,
      interestRate: sub.supportsInterestRate ? params.interestRate : null,
      disbursementDate: params.disbursementDate,
      defaultAccountId:
          params.paymentMethod.showsDefaultAccount ? params.defaultAccountId : null,
      totalAmount: params.totalAmount,
      totalCount: params.totalCount,
      initialPaidCount: params.initialPaidCount,
      guaranteeType:
          primaryGuarantee?.guaranteeType ?? GuaranteeType.none,
      guarantorName: primaryGuarantee?.name,
      guarantees: sanitizedGuarantees,
      referenceCode: sub.supportsReferenceCode
          ? (params.referenceCode?.trim().isEmpty ?? true
              ? null
              : params.referenceCode?.trim())
          : null,
      intervalType: params.intervalType,
      penaltyRate: sub.supportsPenalty ? params.penaltyRate : null,
      reminderDays: params.reminderDays,
      note: params.note?.trim().isEmpty ?? true ? null : params.note?.trim(),
      depositLoanPrincipalToAccount:
          params.depositLoanPrincipalToAccount &&
              (params.depositLoanAccountId ?? params.defaultAccountId) != null &&
              (params.principalAmount ?? 0) > 0,
      depositLoanAccountId:
          params.depositLoanPrincipalToAccount
              ? (params.depositLoanAccountId ?? params.defaultAccountId)
              : null,
      autoCreateCheques:
          params.paymentMethod.isCheque && params.autoCreateCheques,
      isSayadRegistered: params.isSayadRegistered,
      scheduleRows: sanitizedRows,
    );
  }

  static UpdateInstallmentPlanParams sanitizeUpdateParams(
    UpdateInstallmentPlanParams params,
  ) {
    final sub = resolveSubType(params.category, params.subType);
    final sanitizedGuarantees = resolveGuarantees(
      supportsGuarantee: sub.supportsGuarantee,
      legacyType: params.guaranteeType,
      legacyGuarantorName: params.guarantorName,
      guarantees: params.guarantees,
    );
    final primaryGuarantee =
        sanitizedGuarantees.isNotEmpty ? sanitizedGuarantees.first : null;

    return UpdateInstallmentPlanParams(
      planId: params.planId,
      category: params.category,
      subType: sub,
      paymentMethod: params.paymentMethod,
      title: params.title.trim(),
      providerName: params.providerName.trim(),
      personId: sub.supportsPerson ? params.personId : null,
      principalAmount:
          (params.principalAmount != null && params.principalAmount! > 0)
              ? params.principalAmount
              : null,
      downPayment:
          (sub.supportsDownPayment &&
                  params.downPayment != null &&
                  params.downPayment! > 0)
              ? params.downPayment
              : null,
      upfrontFee:
          (sub.supportsUpfrontFee &&
                  params.upfrontFee != null &&
                  params.upfrontFee! > 0)
              ? params.upfrontFee
              : null,
      interestRate: sub.supportsInterestRate ? params.interestRate : null,
      disbursementDate: params.disbursementDate,
      defaultAccountId:
          params.paymentMethod.showsDefaultAccount ? params.defaultAccountId : null,
      guaranteeType:
          primaryGuarantee?.guaranteeType ?? GuaranteeType.none,
      guarantorName: primaryGuarantee?.name,
      guarantees: sanitizedGuarantees,
      referenceCode: sub.supportsReferenceCode
          ? (params.referenceCode?.trim().isEmpty ?? true
              ? null
              : params.referenceCode?.trim())
          : null,
      penaltyRate: sub.supportsPenalty ? params.penaltyRate : null,
      reminderDays: params.reminderDays,
      note: params.note?.trim().isEmpty ?? true ? null : params.note?.trim(),
      rescheduleFirstOpenDueDateEpoch:
          params.rescheduleFirstOpenDueDateEpoch != null
              ? JalaliDateUtils.normalizeEpochToNoon(
                  params.rescheduleFirstOpenDueDateEpoch!,
                )
              : null,
    );
  }
}
