import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';

class UpdatePersonUseCase {
  final PersonRepository _repository;

  const UpdatePersonUseCase(this._repository);

  Future<Result<void>> call(UpdatePersonParams params) {
    if (params.id <= 0) {
      return Future.value(
        const Err(ValidationFailure('شناسه شخص معتبر نیست')),
      );
    }
    final trimmedName = params.name.trim();
    if (trimmedName.isEmpty) {
      return Future.value(
        const Err(ValidationFailure('نام شخص نمی‌تواند خالی باشد')),
      );
    }

    final normalizedPhone = _normalizeDigitsOrNull(params.phone);
    final normalizedCard = _normalizeDigitsOrNull(params.cardNumber);
    if (normalizedCard != null && normalizedCard.length != 16) {
      return Future.value(
        const Err(ValidationFailure('شماره کارت باید ۱۶ رقم باشد')),
      );
    }

    final normalizedIban = _normalizeIbanOrNull(params.iban);
    if (normalizedIban != null && normalizedIban.length != 26) {
      return Future.value(
        const Err(
          ValidationFailure('شماره شبا باید ۲۴ رقم (به همراه IR: ۲۶ کاراکتر) باشد'),
        ),
      );
    }

    return _repository.updatePerson(
      UpdatePersonParams(
        id: params.id,
        name: trimmedName,
        phone: normalizedPhone,
        cardNumber: normalizedCard,
        iban: normalizedIban,
        groupTag: params.groupTag,
        includeInNetWorth: params.includeInNetWorth,
      ),
    );
  }

  static String? _normalizeDigitsOrNull(String? raw) {
    if (raw == null) return null;
    final digits = CurrencyFormatter.toEnglishDigits(raw)
        .replaceAll(RegExp(r'[^0-9+]'), '')
        .trim();
    return digits.isEmpty ? null : digits;
  }

  static String? _normalizeIbanOrNull(String? raw) {
    if (raw == null) return null;
    var cleaned = CurrencyFormatter.toEnglishDigits(raw)
        .replaceAll(RegExp(r'\s+|-'), '')
        .toUpperCase()
        .trim();
    if (cleaned.isEmpty) return null;
    if (RegExp(r'^\d{24}$').hasMatch(cleaned)) {
      cleaned = 'IR$cleaned';
    }
    return cleaned;
  }
}
