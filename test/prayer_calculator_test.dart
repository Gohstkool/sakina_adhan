import 'package:flutter_test/flutter_test.dart';
import 'package:sakina_adhan/core/prayer_calculator.dart';
import 'package:sakina_adhan/data/cities_data.dart';
import 'package:sakina_adhan/models/app_settings.dart';

void main() {
  group('PrayerCalculator', () {
    test('calculates ordered daily prayer times for Cairo (Egyptian method)', () {
      final cairo = cityById('cairo');
      final schedule = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 3, 21),
        latitude: cairo.latitude,
        longitude: cairo.longitude,
        timeZoneOffsetHours: cairo.timeZoneOffsetHours,
        method: CalculationMethod.egyptian,
        madhhab: AsrMadhhab.shafii,
      );

      expect(schedule.fajr.isBefore(schedule.sunrise), isTrue);
      expect(schedule.sunrise.isBefore(schedule.dhuhr), isTrue);
      expect(schedule.dhuhr.isBefore(schedule.asr), isTrue);
      expect(schedule.asr.isBefore(schedule.maghrib), isTrue);
      expect(schedule.maghrib.isBefore(schedule.isha), isTrue);

      // Equinox sanity checks for Cairo (UTC+2, ~31.2E)
      expect(schedule.dhuhr.hour, 12);
      expect(schedule.fajr.hour, inInclusiveRange(4, 5));
      expect(schedule.maghrib.hour, 18);
    });

    test('Umm al-Qura sets Isha exactly 90 minutes after Maghrib', () {
      final makkah = cityById('makkah');
      final schedule = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 6, 15),
        latitude: makkah.latitude,
        longitude: makkah.longitude,
        timeZoneOffsetHours: makkah.timeZoneOffsetHours,
        method: CalculationMethod.ummAlQura,
        madhhab: AsrMadhhab.shafii,
      );

      final diff = schedule.isha.difference(schedule.maghrib).inMinutes;
      expect(diff, 90);
    });

    test('Hanafi Asr is later than Shafi Asr', () {
      final cairo = cityById('cairo');
      final shafii = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 5, 1),
        latitude: cairo.latitude,
        longitude: cairo.longitude,
        timeZoneOffsetHours: cairo.timeZoneOffsetHours,
        method: CalculationMethod.egyptian,
        madhhab: AsrMadhhab.shafii,
      );
      final hanafi = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 5, 1),
        latitude: cairo.latitude,
        longitude: cairo.longitude,
        timeZoneOffsetHours: cairo.timeZoneOffsetHours,
        method: CalculationMethod.egyptian,
        madhhab: AsrMadhhab.hanafi,
      );

      expect(hanafi.asr.isAfter(shafii.asr), isTrue);
    });

    test('nextPrayer wraps to tomorrow Fajr after Isha', () {
      final cairo = cityById('cairo');
      final today = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 4, 10),
        latitude: cairo.latitude,
        longitude: cairo.longitude,
        timeZoneOffsetHours: cairo.timeZoneOffsetHours,
        method: CalculationMethod.egyptian,
        madhhab: AsrMadhhab.shafii,
      );
      final tomorrow = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 4, 11),
        latitude: cairo.latitude,
        longitude: cairo.longitude,
        timeZoneOffsetHours: cairo.timeZoneOffsetHours,
        method: CalculationMethod.egyptian,
        madhhab: AsrMadhhab.shafii,
      );
      final yesterday = PrayerCalculator.calculateForDate(
        date: DateTime(2026, 4, 9),
        latitude: cairo.latitude,
        longitude: cairo.longitude,
        timeZoneOffsetHours: cairo.timeZoneOffsetHours,
        method: CalculationMethod.egyptian,
        madhhab: AsrMadhhab.shafii,
      );

      final lateNight = DateTime(2026, 4, 10, 23, 30);
      final next = PrayerCalculator.nextPrayer(
        now: lateNight,
        today: today,
        tomorrow: tomorrow,
        yesterday: yesterday,
      );

      expect(next.prayer, PrayerId.fajr);
      expect(next.time, tomorrow.fajr);
      expect(next.remaining.inHours, greaterThanOrEqualTo(3));
    });

    test('formats Arabic 12-hour time and countdown strings cleanly', () {
      expect(formatArabicTime(DateTime(2026, 1, 1, 15, 30)), '03:30 م');
      expect(formatArabicTime(DateTime(2026, 1, 1, 4, 5)), '04:05 ص');
      expect(formatCountdown(const Duration(hours: 1, minutes: 5, seconds: 9)),
          '01:05:09');
      expect(
        formatCountdown(const Duration(minutes: 8, seconds: 42), compact: true),
        '08:42',
      );
    });
  });
}
