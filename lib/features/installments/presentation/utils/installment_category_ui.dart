import 'package:flutter/material.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:ui_kit/theme/ui_color.dart';

abstract final class InstallmentCategoryUi {
  static IconData iconFor({
    required InstallmentCategory category,
    InstallmentSubType? subType,
  }) {
    if (subType == InstallmentSubType.homeFund) {
      return Icons.savings_outlined;
    }
    if (subType == InstallmentSubType.leasing) {
      return Icons.directions_car_outlined;
    }
    if (subType == InstallmentSubType.insurance) {
      return Icons.shield_outlined;
    }
    if (subType == InstallmentSubType.medicalEducation) {
      return Icons.school_outlined;
    }
    if (subType == InstallmentSubType.government ||
        subType == InstallmentSubType.legal) {
      return Icons.gavel_outlined;
    }
    if (subType == InstallmentSubType.bnplPlatform) {
      return Icons.credit_score_outlined;
    }
    return switch (category) {
      InstallmentCategory.bankLoan => Icons.account_balance_outlined,
      InstallmentCategory.personalInstallment => Icons.handshake_outlined,
      InstallmentCategory.storeBnpl => Icons.shopping_bag_outlined,
    };
  }

  static Color bgColor(InstallmentCategory category) => switch (category) {
        InstallmentCategory.bankLoan => BgColor.primaryLight,
        InstallmentCategory.personalInstallment => BgColor.infoLight,
        InstallmentCategory.storeBnpl => BgColor.accentLight,
      };

  static Color iconColor(InstallmentCategory category) => switch (category) {
        InstallmentCategory.bankLoan => IconColor.primary,
        InstallmentCategory.personalInstallment => IconColor.info,
        InstallmentCategory.storeBnpl => IconColor.accent,
      };

  static Color textColor(InstallmentCategory category) => switch (category) {
        InstallmentCategory.bankLoan => ContentColor.primary,
        InstallmentCategory.personalInstallment => ContentColor.info,
        InstallmentCategory.storeBnpl => ContentColor.accent,
      };

  static IconData paymentMethodIcon(InstallmentPaymentMethod method) =>
      switch (method) {
        InstallmentPaymentMethod.autoDebit => Icons.autorenew_rounded,
        InstallmentPaymentMethod.manual => Icons.credit_card_outlined,
        InstallmentPaymentMethod.cheque => Icons.receipt_long_outlined,
        InstallmentPaymentMethod.salaryDeduction =>
          Icons.account_balance_wallet_outlined,
        InstallmentPaymentMethod.cash => Icons.payments_outlined,
        InstallmentPaymentMethod.platformWallet =>
          Icons.account_balance_wallet_rounded,
      };
}
