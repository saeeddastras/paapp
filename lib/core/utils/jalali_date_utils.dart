import 'package:shamsi_date/shamsi_date.dart';

abstract final class JalaliDateUtils {
  static String formatEpoch(int epochMillis, {bool persianDigits = true}) {
    final jalali = jalaliFromEpoch(epochMillis);
    return formatJalali(jalali, persianDigits: persianDigits);
  }

  static String formatDateTime(DateTime dateTime, {bool persianDigits = true}) {
    final jalali = Jalali.fromDateTime(dateTime);
    return formatJalali(jalali, persianDigits: persianDigits);
  }

  static String formatJalali(Jalali jalali, {bool persianDigits = true}) {
    final f = jalali.formatter;
    final raw = '${f.yyyy}/${f.mm}/${f.dd}';
    return persianDigits ? toPersianDigits(raw) : raw;
  }

  static String formatFull(int epochMillis, {bool persianDigits = true}) {
    final jalali = jalaliFromEpoch(epochMillis);
    final f = jalali.formatter;
    final raw = '${f.wN} ${f.d} ${f.mN} ${f.yyyy}';
    return persianDigits ? toPersianDigits(raw) : raw;
  }

  static String formatMonthYear(int epochMillis, {bool persianDigits = true}) {
    final jalali = jalaliFromEpoch(epochMillis);
    final f = jalali.formatter;
    final raw = '${f.mN} ${f.yyyy}';
    return persianDigits ? toPersianDigits(raw) : raw;
  }

  static int nowEpochUtc() => DateTime.now().toUtc().millisecondsSinceEpoch;

  static Jalali todayJalali() => Jalali.fromDateTime(DateTime.now());

  static Jalali jalaliFromEpoch(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(
      epochMillis,
      isUtc: true,
    ).toLocal();
    return Jalali.fromDateTime(dt);
  }

  /// Normalizes a date-only [Jalali] value to 12:00 local time, stored as UTC epoch millis.
  static int epochFromJalali(Jalali jalali) {
    final g = jalali.toGregorian();
    final localNoon = DateTime(g.year, g.month, g.day, 12, 0, 0);
    return localNoon.toUtc().millisecondsSinceEpoch;
  }

  /// Normalizes a [DateTime] to 12:00 local time, stored as UTC epoch millis.
  static int normalizeDateTimeToNoonEpoch(DateTime dateTime) {
    final local = dateTime.toLocal();
    return DateTime(local.year, local.month, local.day, 12, 0, 0)
        .toUtc()
        .millisecondsSinceEpoch;
  }

  /// Normalizes an existing epoch to 12:00 local time of its Jalali day.
  static int normalizeEpochToNoon(int epochMillis) {
    return epochFromJalali(jalaliFromEpoch(epochMillis));
  }

  /// Compares two [Jalali] dates solely by `(year, month, day)`.
  /// Returns `< 0` if [a] < [b], `0` if equal, `> 0` if [a] > [b].
  static int compareJalaliDay(Jalali a, Jalali b) {
    if (a.year != b.year) return a.year.compareTo(b.year);
    if (a.month != b.month) return a.month.compareTo(b.month);
    return a.day.compareTo(b.day);
  }

  /// Returns signed day difference `to - from` using Jalali calendar days.
  static int daysBetweenJalali(Jalali from, Jalali to) {
    final gFrom = from.toGregorian();
    final gTo = to.toGregorian();
    final fromUtcNoon = DateTime.utc(gFrom.year, gFrom.month, gFrom.day, 12);
    final toUtcNoon = DateTime.utc(gTo.year, gTo.month, gTo.day, 12);
    return toUtcNoon.difference(fromUtcNoon).inDays;
  }

  static Jalali startOfJalaliMonth(Jalali date) {
    return Jalali(date.year, date.month, 1);
  }

  static Jalali endOfJalaliMonth(Jalali date) {
    return Jalali(date.year, date.month, date.monthLength);
  }

  static String periodKeyFromJalali(Jalali date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  static String periodKeyFromEpoch(int epochMillis) {
    return periodKeyFromJalali(jalaliFromEpoch(epochMillis));
  }

  /// Adds [monthsToAdd] to [anchor] while preserving [preferredDay] (defaulting to `anchor.day`)
  /// with Month-End Clamping (e.g., day 31 clamps to 30 in Mehr..Bahman and 29/30 in Esfand,
  /// then restores back to 31 in Farvardin of the next year).
  static Jalali addMonthsWithClamping(
    Jalali anchor,
    int monthsToAdd, {
    int? preferredDay,
  }) {
    final totalMonths = (anchor.year * 12 + (anchor.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final desiredDay = preferredDay ?? anchor.day;
    final maxDay = Jalali(targetYear, targetMonth, 1).monthLength;
    final clampedDay = desiredDay > maxDay ? maxDay : desiredDay;
    return Jalali(targetYear, targetMonth, clampedDay);
  }

  /// Adds [daysToAdd] calendar days to a [Jalali] date.
  static Jalali addDays(Jalali anchor, int daysToAdd) {
    final g = anchor.toGregorian();
    final dt = DateTime.utc(g.year, g.month, g.day, 12).add(
      Duration(days: daysToAdd),
    );
    return Jalali.fromDateTime(dt);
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
}
