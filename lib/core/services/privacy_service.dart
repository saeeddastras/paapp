import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';

class PrivacyService extends GetxService {
  final RxBool isPrivacyMode = false.obs;

  void togglePrivacyMode() {
    isPrivacyMode.value = !isPrivacyMode.value;
  }

  void setPrivacyMode(bool enabled) {
    isPrivacyMode.value = enabled;
  }

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (isPrivacyMode.value) {
      return withCurrency
          ? '${AppStrings.maskedAmount} ${AppStrings.toman}'
          : AppStrings.maskedAmount;
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  String formatSignedAmount(int amount, {bool withCurrency = true}) {
    if (isPrivacyMode.value) {
      return withCurrency
          ? '${AppStrings.maskedAmount} ${AppStrings.toman}'
          : AppStrings.maskedAmount;
    }
    if (amount < 0) {
      return '- ${CurrencyFormatter.format(amount.abs(), withCurrency: withCurrency)}';
    }
    if (amount > 0) {
      return '+ ${CurrencyFormatter.format(amount, withCurrency: withCurrency)}';
    }
    return CurrencyFormatter.format(0, withCurrency: withCurrency);
  }
}
