import 'package:flutter_test/flutter_test.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() {
  group('JalaliDateUtils', () {
    test('epochFromJalali normalizes to 12:00 local time and round-trips', () {
      final source = Jalali(1405, 6, 31);
      final epoch = JalaliDateUtils.epochFromJalali(source);
      final local = DateTime.fromMillisecondsSinceEpoch(
        epoch,
        isUtc: true,
      ).toLocal();
      expect(local.hour, 12);
      expect(local.minute, 0);
      expect(local.second, 0);

      final roundTripped = JalaliDateUtils.jalaliFromEpoch(epoch);
      expect(roundTripped.year, 1405);
      expect(roundTripped.month, 6);
      expect(roundTripped.day, 31);
    });

    test('compareJalaliDay and daysBetweenJalali use calendar day precision',
        () {
      final a = Jalali(1405, 1, 10);
      final b = Jalali(1405, 1, 15);
      expect(JalaliDateUtils.compareJalaliDay(a, b), lessThan(0));
      expect(JalaliDateUtils.compareJalaliDay(b, a), greaterThan(0));
      expect(JalaliDateUtils.compareJalaliDay(a, Jalali(1405, 1, 10)), 0);
      expect(JalaliDateUtils.daysBetweenJalali(a, b), 5);
      expect(JalaliDateUtils.daysBetweenJalali(b, a), -5);
    });

    test('endOfJalaliMonth respects 31, 30, 29 and leap Esfand 30 days', () {
      expect(JalaliDateUtils.endOfJalaliMonth(Jalali(1405, 1, 5)).day, 31);
      expect(JalaliDateUtils.endOfJalaliMonth(Jalali(1405, 7, 5)).day, 30);
      expect(JalaliDateUtils.endOfJalaliMonth(Jalali(1405, 12, 1)).day, 29);
      expect(JalaliDateUtils.endOfJalaliMonth(Jalali(1403, 12, 1)).day, 30);
    });

    test('addMonthsWithClamping clamps and restores preferredDay cleanly', () {
      final anchor = Jalali(1405, 1, 31);
      final mehr = JalaliDateUtils.addMonthsWithClamping(anchor, 6);
      expect(mehr, Jalali(1405, 7, 30));

      final esfand = JalaliDateUtils.addMonthsWithClamping(anchor, 11);
      expect(esfand, Jalali(1405, 12, 29));

      final nextFarvardin = JalaliDateUtils.addMonthsWithClamping(anchor, 12);
      expect(nextFarvardin, Jalali(1406, 1, 31));

      final leapAnchor = Jalali(1403, 11, 30);
      final leapEsfand = JalaliDateUtils.addMonthsWithClamping(leapAnchor, 1);
      expect(leapEsfand, Jalali(1403, 12, 30));
    });

    test('periodKeyFromJalali pads single-digit months', () {
      expect(JalaliDateUtils.periodKeyFromJalali(Jalali(1405, 3, 2)), '1405-03');
      expect(
        JalaliDateUtils.periodKeyFromJalali(Jalali(1405, 11, 20)),
        '1405-11',
      );
    });
  });

  group('CurrencyFormatter', () {
    test('parse handles Persian, Arabic, and English digits with separators',
        () {
      expect(CurrencyFormatter.parse('۱۲٬۵۰۰٬۰۰۰'), 12500000);
      expect(CurrencyFormatter.parse('١٢٣٤٥'), 12345);
      expect(CurrencyFormatter.parse('1,200,000'), 1200000);
      expect(CurrencyFormatter.parse('   '), isNull);
    });

    test('toWords converts Toman amounts into readable Persian words', () {
      expect(CurrencyFormatter.toWords(0), 'صفر تومان');
      expect(CurrencyFormatter.toWords(1000), 'یک هزار تومان');
      expect(
        CurrencyFormatter.toWords(12500000),
        'دوازده میلیون و پانصد هزار تومان',
      );
      expect(
        CurrencyFormatter.toWords(1000000000),
        'یک میلیارد تومان',
      );
    });
  });
}
