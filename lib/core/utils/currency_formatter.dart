import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';

abstract final class CurrencyFormatter {
  static final NumberFormat _persianDecimal = NumberFormat('#,###', 'fa_IR');

  static String format(int amount, {bool withCurrency = true}) {
    final formatted = _persianDecimal.format(amount);
    return withCurrency ? '$formatted ${AppStrings.toman}' : formatted;
  }

  static int? parse(String rawInput) {
    final normalized = toEnglishDigits(rawInput)
        .replaceAll(',', '')
        .replaceAll('٬', '')
        .trim();
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  static String toEnglishDigits(String input) {
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(persianDigits[i], '$i');
      output = output.replaceAll(arabicDigits[i], '$i');
    }
    return output;
  }

  static String toPersianDigits(String input) {
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(englishDigits[i], persianDigits[i]);
    }
    return output;
  }

  /// Converts a positive Toman integer into readable Persian words (e.g., `۱۲٬۵۰۰٬۰۰۰` -> `دوازده میلیون و پانصد هزار تومان`).
  static String toWords(int amount, {bool withCurrency = true}) {
    if (amount == 0) {
      return withCurrency ? 'صفر ${AppStrings.toman}' : 'صفر';
    }
    final isNegative = amount < 0;
    var remaining = amount.abs();

    const scales = ['', 'هزار', 'میلیون', 'میلیارد', 'تریلیون'];
    final parts = <String>[];
    var scaleIndex = 0;

    while (remaining > 0 && scaleIndex < scales.length) {
      final chunk = remaining % 1000;
      if (chunk > 0) {
        final chunkWords = _threeDigitsToWords(chunk);
        final scale = scales[scaleIndex];
        parts.insert(0, scale.isEmpty ? chunkWords : '$chunkWords $scale');
      }
      remaining ~/= 1000;
      scaleIndex++;
    }

    final prefix = isNegative ? 'منفی ' : '';
    final joined = parts.join(' و ');
    return withCurrency ? '$prefix$joined ${AppStrings.toman}' : '$prefix$joined';
  }

  static String _threeDigitsToWords(int number) {
    const ones = [
      '',
      'یک',
      'دو',
      'سه',
      'چهار',
      'پنج',
      'شش',
      'هفت',
      'هشت',
      'نه',
    ];
    const teens = [
      'ده',
      'یازده',
      'دوازده',
      'سیزده',
      'چهارده',
      'پانزده',
      'شانزده',
      'هفده',
      'هجده',
      'نوزده',
    ];
    const tens = [
      '',
      '',
      'بیست',
      'سی',
      'چهل',
      'پنجاه',
      'شصت',
      'هفتاد',
      'هشتاد',
      'نود',
    ];
    const hundreds = [
      '',
      'صد',
      'دویست',
      'سیصد',
      'چهارصد',
      'پانصد',
      'ششصد',
      'هفتصد',
      'هشتصد',
      'نهصد',
    ];

    final parts = <String>[];
    final h = number ~/ 100;
    final rem = number % 100;
    if (h > 0) parts.add(hundreds[h]);
    if (rem >= 10 && rem <= 19) {
      parts.add(teens[rem - 10]);
    } else {
      final t = rem ~/ 10;
      final o = rem % 10;
      if (t > 0) parts.add(tens[t]);
      if (o > 0) parts.add(ones[o]);
    }
    return parts.join(' و ');
  }
}
