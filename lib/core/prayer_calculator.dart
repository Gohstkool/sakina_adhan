import 'dart:math' as math;

import '../models/app_settings.dart';

class PrayerTimeEntry {
  const PrayerTimeEntry({
    required this.id,
    required this.time,
  });

  final PrayerId id;
  final DateTime time;
}

class DailyPrayerSchedule {
  const DailyPrayerSchedule({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  List<PrayerTimeEntry> get allEntries => [
        PrayerTimeEntry(id: PrayerId.fajr, time: fajr),
        PrayerTimeEntry(id: PrayerId.sunrise, time: sunrise),
        PrayerTimeEntry(id: PrayerId.dhuhr, time: dhuhr),
        PrayerTimeEntry(id: PrayerId.asr, time: asr),
        PrayerTimeEntry(id: PrayerId.maghrib, time: maghrib),
        PrayerTimeEntry(id: PrayerId.isha, time: isha),
      ];

  List<PrayerTimeEntry> get obligatoryEntries => [
        PrayerTimeEntry(id: PrayerId.fajr, time: fajr),
        PrayerTimeEntry(id: PrayerId.dhuhr, time: dhuhr),
        PrayerTimeEntry(id: PrayerId.asr, time: asr),
        PrayerTimeEntry(id: PrayerId.maghrib, time: maghrib),
        PrayerTimeEntry(id: PrayerId.isha, time: isha),
      ];

  DateTime timeFor(PrayerId id) {
    switch (id) {
      case PrayerId.fajr:
        return fajr;
      case PrayerId.sunrise:
        return sunrise;
      case PrayerId.dhuhr:
        return dhuhr;
      case PrayerId.asr:
        return asr;
      case PrayerId.maghrib:
        return maghrib;
      case PrayerId.isha:
        return isha;
    }
  }
}

class NextPrayerInfo {
  const NextPrayerInfo({
    required this.prayer,
    required this.time,
    required this.previousTime,
    required this.remaining,
    required this.progress,
  });

  final PrayerId prayer;
  final DateTime time;
  final DateTime previousTime;
  final Duration remaining;

  /// Progress from previous prayer to next prayer in [0.0, 1.0].
  final double progress;
}

class _MethodParams {
  const _MethodParams({
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutesAfterMaghrib,
  });

  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaMinutesAfterMaghrib;
}

/// Pure-Dart offline astronomical prayer times calculator.
/// Uses the standard solar declination and equation-of-time equations
/// (PrayTimes.org methodology) with sub-minute accuracy and zero dependencies.
class PrayerCalculator {
  const PrayerCalculator._();

  static _MethodParams _paramsFor(CalculationMethod method) {
    switch (method) {
      case CalculationMethod.egyptian:
        return const _MethodParams(fajrAngle: 19.5, ishaAngle: 17.5);
      case CalculationMethod.ummAlQura:
        return const _MethodParams(fajrAngle: 18.5, ishaMinutesAfterMaghrib: 90);
      case CalculationMethod.muslimWorldLeague:
        return const _MethodParams(fajrAngle: 18.0, ishaAngle: 17.0);
      case CalculationMethod.karachi:
        return const _MethodParams(fajrAngle: 18.0, ishaAngle: 18.0);
      case CalculationMethod.isna:
        return const _MethodParams(fajrAngle: 15.0, ishaAngle: 15.0);
      case CalculationMethod.kuwait:
        return const _MethodParams(fajrAngle: 18.0, ishaAngle: 17.5);
      case CalculationMethod.qatar:
        return const _MethodParams(fajrAngle: 18.0, ishaMinutesAfterMaghrib: 90);
    }
  }

  static DailyPrayerSchedule calculateForDate({
    required DateTime date,
    required double latitude,
    required double longitude,
    required double timeZoneOffsetHours,
    required CalculationMethod method,
    required AsrMadhhab madhhab,
  }) {
    final baseDate = DateTime(date.year, date.month, date.day);
    final jd = _julianDate(baseDate.year, baseDate.month, baseDate.day) -
        longitude / (15.0 * 24.0);
    final params = _paramsFor(method);

    // Initial day fraction estimates
    var tFajr = 5.0 / 24.0;
    var tSunrise = 6.0 / 24.0;
    var tDhuhr = 12.0 / 24.0;
    var tAsr = 15.0 / 24.0;
    var tSunset = 18.0 / 24.0;
    var tIsha = 19.0 / 24.0;

    // Two iterations converge to sub-second solar precision
    for (var i = 0; i < 2; i++) {
      final fajrH = _sunAngleTime(jd, latitude, params.fajrAngle, tFajr, true);
      final sunriseH = _sunAngleTime(jd, latitude, 0.833, tSunrise, true);
      final dhuhrH = _midDay(jd, tDhuhr);
      final asrFactor = madhhab == AsrMadhhab.hanafi ? 2.0 : 1.0;
      final asrH = _asrTime(jd, latitude, asrFactor, tAsr);
      final sunsetH = _sunAngleTime(jd, latitude, 0.833, tSunset, false);
      final ishaH = params.ishaMinutesAfterMaghrib != null
          ? sunsetH + (params.ishaMinutesAfterMaghrib! / 60.0)
          : _sunAngleTime(jd, latitude, params.ishaAngle!, tIsha, false);

      tFajr = fajrH / 24.0;
      tSunrise = sunriseH / 24.0;
      tDhuhr = dhuhrH / 24.0;
      tAsr = asrH / 24.0;
      tSunset = sunsetH / 24.0;
      tIsha = ishaH / 24.0;
    }

    final tzAdjust = timeZoneOffsetHours - longitude / 15.0;

    return DailyPrayerSchedule(
      date: baseDate,
      fajr: _hoursToDateTime(baseDate, tFajr * 24.0 + tzAdjust),
      sunrise: _hoursToDateTime(baseDate, tSunrise * 24.0 + tzAdjust),
      dhuhr: _hoursToDateTime(baseDate, tDhuhr * 24.0 + tzAdjust),
      asr: _hoursToDateTime(baseDate, tAsr * 24.0 + tzAdjust),
      maghrib: _hoursToDateTime(baseDate, tSunset * 24.0 + tzAdjust),
      isha: _hoursToDateTime(baseDate, tIsha * 24.0 + tzAdjust),
    );
  }

  /// Finds the next obligatory prayer relative to [now] (wrapping to tomorrow's Fajr after Isha).
  static NextPrayerInfo nextPrayer({
    required DateTime now,
    required DailyPrayerSchedule today,
    required DailyPrayerSchedule tomorrow,
    required DailyPrayerSchedule yesterday,
  }) {
    final list = today.obligatoryEntries;
    for (var i = 0; i < list.length; i++) {
      final entry = list[i];
      if (entry.time.isAfter(now)) {
        final prev = i == 0 ? yesterday.isha : list[i - 1].time;
        return _buildNextInfo(
          prayer: entry.id,
          nextTime: entry.time,
          prevTime: prev,
          now: now,
        );
      }
    }

    // After today's Isha -> tomorrow's Fajr
    return _buildNextInfo(
      prayer: PrayerId.fajr,
      nextTime: tomorrow.fajr,
      prevTime: today.isha,
      now: now,
    );
  }

  static NextPrayerInfo _buildNextInfo({
    required PrayerId prayer,
    required DateTime nextTime,
    required DateTime prevTime,
    required DateTime now,
  }) {
    final remaining = nextTime.difference(now);
    final totalSpan = nextTime.difference(prevTime).inSeconds;
    final elapsed = now.difference(prevTime).inSeconds;
    final progress = totalSpan > 0
        ? (elapsed / totalSpan).clamp(0.0, 1.0)
        : 0.0;

    return NextPrayerInfo(
      prayer: prayer,
      time: nextTime,
      previousTime: prevTime,
      remaining: remaining.isNegative ? Duration.zero : remaining,
      progress: progress,
    );
  }

  static double _julianDate(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100.0).floor();
    final b = 2 - a + (a / 4.0).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;
  }

  static ({double decl, double eqt}) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * _sinD(g) + 0.020 * _sinD(2 * g));
    final e = 23.439 - 0.00000036 * d;
    final ra = _atan2D(_cosD(e) * _sinD(l), _cosD(l)) / 15.0;
    final eqt = q / 15.0 - _fixHour(ra);
    final decl = _asinD(_sinD(e) * _sinD(l));
    return (decl: decl, eqt: eqt);
  }

  static double _midDay(double jd, double dayFraction) {
    final eqt = _sunPosition(jd + dayFraction).eqt;
    return _fixHour(12.0 - eqt);
  }

  static double _sunAngleTime(
    double jd,
    double lat,
    double angle,
    double dayFraction,
    bool ccw,
  ) {
    final decl = _sunPosition(jd + dayFraction).decl;
    final noon = _midDay(jd, dayFraction);
    final cosH = (-_sinD(angle) - _sinD(decl) * _sinD(lat)) /
        (_cosD(decl) * _cosD(lat));
    final clamped = cosH.clamp(-1.0, 1.0);
    final t = _acosD(clamped) / 15.0;
    return noon + (ccw ? -t : t);
  }

  static double _asrTime(
    double jd,
    double lat,
    double factor,
    double dayFraction,
  ) {
    final decl = _sunPosition(jd + dayFraction).decl;
    final angle = -_acotD(factor + _tanD((lat - decl).abs()));
    return _sunAngleTime(jd, lat, angle, dayFraction, false);
  }

  static DateTime _hoursToDateTime(DateTime baseDate, double hours) {
    final normalized = _fixHour(hours);
    final totalMinutes = (normalized * 60.0).round();
    final h = (totalMinutes ~/ 60) % 24;
    final m = totalMinutes % 60;
    return DateTime(baseDate.year, baseDate.month, baseDate.day, h, m);
  }

  static double _dtr(double deg) => deg * math.pi / 180.0;
  static double _rtd(double rad) => rad * 180.0 / math.pi;
  static double _sinD(double d) => math.sin(_dtr(d));
  static double _cosD(double d) => math.cos(_dtr(d));
  static double _tanD(double d) => math.tan(_dtr(d));
  static double _asinD(double x) => _rtd(math.asin(x));
  static double _acosD(double x) => _rtd(math.acos(x));
  static double _atan2D(double y, double x) => _rtd(math.atan2(y, x));
  static double _acotD(double x) => _rtd(math.atan(1.0 / x));

  static double _fixAngle(double a) => _fix(a, 360.0);
  static double _fixHour(double h) => _fix(h, 24.0);
  static double _fix(double a, double b) {
    final r = a - b * (a / b).floor();
    return r < 0 ? r + b : r;
  }
}

/// Formats a [DateTime] into 12-hour Arabic display (e.g. `03:30 م`).
String formatArabicTime(DateTime dt) {
  final isPm = dt.hour >= 12;
  var hour12 = dt.hour % 12;
  if (hour12 == 0) hour12 = 12;
  final h = hour12.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m ${isPm ? 'م' : 'ص'}';
}

/// Formats a [Duration] into `HH:MM:SS` or `MM:SS`.
String formatCountdown(Duration d, {bool compact = false}) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  if (compact && h == 0) {
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
