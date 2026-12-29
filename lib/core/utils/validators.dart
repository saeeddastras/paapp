import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';

abstract final class Validators {
  static String? requiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.requiredFieldError;
    }
    return null;
  }

  static String? positiveAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.requiredFieldError;
    }
    final parsed = CurrencyFormatter.parse(value);
    if (parsed == null || parsed <= 0) {
      return AppStrings.invalidAmountError;
    }
    return null;
  }
}
