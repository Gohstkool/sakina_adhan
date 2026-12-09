import 'app_settings.dart';

/// Independent configuration for the Adhan entry alarm of a single prayer.
class PrayerAdhanConfig {
  const PrayerAdhanConfig({
    required this.enabled,
    required this.audioId,
    required this.volume,
    required this.preAdhanEnabled,
    required this.preAdhanMinutes,
    required this.preAdhanAudioId,
  });

  final bool enabled;
  final String audioId;
  final double volume;
  final bool preAdhanEnabled;
  final int preAdhanMinutes;
  final String preAdhanAudioId;

  PrayerAdhanConfig copyWith({
    bool? enabled,
    String? audioId,
    double? volume,
    bool? preAdhanEnabled,
    int? preAdhanMinutes,
    String? preAdhanAudioId,
  }) {
    return PrayerAdhanConfig(
      enabled: enabled ?? this.enabled,
      audioId: audioId ?? this.audioId,
      volume: volume ?? this.volume,
      preAdhanEnabled: preAdhanEnabled ?? this.preAdhanEnabled,
      preAdhanMinutes: preAdhanMinutes ?? this.preAdhanMinutes,
      preAdhanAudioId: preAdhanAudioId ?? this.preAdhanAudioId,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'audioId': audioId,
        'volume': volume,
        'preAdhanEnabled': preAdhanEnabled,
        'preAdhanMinutes': preAdhanMinutes,
        'preAdhanAudioId': preAdhanAudioId,
      };

  factory PrayerAdhanConfig.fromJson(
    Map<String, dynamic> json, {
    required PrayerAdhanConfig fallback,
  }) {
    return PrayerAdhanConfig(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : fallback.enabled,
      audioId: json['audioId'] is String ? json['audioId'] as String : fallback.audioId,
      volume: json['volume'] is num
          ? (json['volume'] as num).toDouble().clamp(0.1, 1.0)
          : fallback.volume,
      preAdhanEnabled: json['preAdhanEnabled'] is bool
          ? json['preAdhanEnabled'] as bool
          : fallback.preAdhanEnabled,
      preAdhanMinutes: json['preAdhanMinutes'] is num
          ? (json['preAdhanMinutes'] as num).toInt().clamp(1, 45)
          : fallback.preAdhanMinutes,
      preAdhanAudioId: json['preAdhanAudioId'] is String
          ? json['preAdhanAudioId'] as String
          : fallback.preAdhanAudioId,
    );
  }
}

enum PrayerOffsetRelation {
  beforeAdhan,
  afterAdhan,
}

extension PrayerOffsetRelationX on PrayerOffsetRelation {
  String get arabicLabel {
    switch (this) {
      case PrayerOffsetRelation.beforeAdhan:
        return 'قبل الأذان';
      case PrayerOffsetRelation.afterAdhan:
        return 'بعد الأذان';
    }
  }
}

/// Separate Prayer-Time Audio Adhkar reminder (completely independent from Adhan entry).
/// Example: Play "دعاء ما بعد الأذان" 3 minutes after Adhan, or "أذكار بعد الصلاة" 15 minutes after Adhan.
class PrayerTimeAudioReminder {
  const PrayerTimeAudioReminder({
    required this.id,
    required this.titleAr,
    required this.dhikrText,
    required this.audioId,
    required this.relation,
    required this.offsetMinutes,
    required this.prayers,
    required this.enabled,
    this.volume = 0.9,
  });

  final String id;
  final String titleAr;
  final String dhikrText;
  final String audioId;
  final PrayerOffsetRelation relation;
  final int offsetMinutes;
  final List<PrayerId> prayers;
  final bool enabled;
  final double volume;

  String get scheduleSummary {
    final prayerNames = prayers.length >= 5
        ? 'كل الصلوات'
        : prayers.map((p) => p.arabicName).join('، ');
    return '${relation.arabicLabel} بـ $offsetMinutes دقيقة • $prayerNames';
  }

  PrayerTimeAudioReminder copyWith({
    String? titleAr,
    String? dhikrText,
    String? audioId,
    PrayerOffsetRelation? relation,
    int? offsetMinutes,
    List<PrayerId>? prayers,
    bool? enabled,
    double? volume,
  }) {
    return PrayerTimeAudioReminder(
      id: id,
      titleAr: titleAr ?? this.titleAr,
      dhikrText: dhikrText ?? this.dhikrText,
      audioId: audioId ?? this.audioId,
      relation: relation ?? this.relation,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      prayers: prayers ?? this.prayers,
      enabled: enabled ?? this.enabled,
      volume: volume ?? this.volume,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleAr': titleAr,
        'dhikrText': dhikrText,
        'audioId': audioId,
        'relation': relation.name,
        'offsetMinutes': offsetMinutes,
        'prayers': prayers.map((p) => p.name).toList(),
        'enabled': enabled,
        'volume': volume,
      };

  factory PrayerTimeAudioReminder.fromJson(Map<String, dynamic> json) {
    final rawPrayers = json['prayers'];
    final parsedPrayers = <PrayerId>[];
    if (rawPrayers is List) {
      for (final item in rawPrayers) {
        final found = PrayerId.values.where((p) => p.name == item).firstOrNull;
        if (found != null && found.isObligatory) parsedPrayers.add(found);
      }
    }
    if (parsedPrayers.isEmpty) {
      parsedPrayers.addAll(const [
        PrayerId.fajr,
        PrayerId.dhuhr,
        PrayerId.asr,
        PrayerId.maghrib,
        PrayerId.isha,
      ]);
    }
    return PrayerTimeAudioReminder(
      id: (json['id'] ?? '') as String,
      titleAr: (json['titleAr'] ?? '') as String,
      dhikrText: (json['dhikrText'] ?? '') as String,
      audioId: (json['audioId'] ?? 'prayer_after_adhan_dua') as String,
      relation: PrayerOffsetRelation.values
              .where((r) => r.name == json['relation'])
              .firstOrNull ??
          PrayerOffsetRelation.afterAdhan,
      offsetMinutes: json['offsetMinutes'] is num
          ? (json['offsetMinutes'] as num).toInt().clamp(1, 90)
          : 5,
      prayers: parsedPrayers,
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      volume: json['volume'] is num
          ? (json['volume'] as num).toDouble().clamp(0.1, 1.0)
          : 0.9,
    );
  }
}

enum DhikrScheduleType {
  interval,
  fixedTime,
}

extension DhikrScheduleTypeX on DhikrScheduleType {
  String get arabicLabel {
    switch (this) {
      case DhikrScheduleType.interval:
        return 'متكرر كل مدة';
      case DhikrScheduleType.fixedTime:
        return 'وقت محدد يومياً';
    }
  }
}

/// Independent custom repeating audio Dhikr alarm configured by the user.
class DhikrAudioAlarm {
  const DhikrAudioAlarm({
    required this.id,
    required this.titleAr,
    required this.dhikrText,
    required this.audioId,
    required this.scheduleType,
    required this.intervalMinutes,
    required this.activeStartHour,
    required this.activeEndHour,
    required this.fixedHour,
    required this.fixedMinute,
    required this.weekdays,
    required this.enabled,
    this.volume = 0.85,
  });

  final String id;
  final String titleAr;
  final String dhikrText;
  final String audioId;
  final DhikrScheduleType scheduleType;

  /// Used when [scheduleType] == [DhikrScheduleType.interval].
  final int intervalMinutes;
  final int activeStartHour;
  final int activeEndHour;

  /// Used when [scheduleType] == [DhikrScheduleType.fixedTime].
  final int fixedHour;
  final int fixedMinute;

  /// ISO weekday numbers (1 = Mon .. 5 = Fri .. 7 = Sun). Empty means every day.
  final List<int> weekdays;
  final bool enabled;
  final double volume;

  String get scheduleSummary {
    final dayLabel = weekdays.isEmpty || weekdays.length == 7
        ? 'يومياً'
        : weekdays.map(_arabicWeekday).join('، ');
    if (scheduleType == DhikrScheduleType.interval) {
      return 'كل $intervalMinutes دقيقة (من ${_fmtHour(activeStartHour)} إلى ${_fmtHour(activeEndHour)}) • $dayLabel';
    }
    final pm = fixedHour >= 12;
    var h12 = fixedHour % 12;
    if (h12 == 0) h12 = 12;
    final hh = h12.toString().padLeft(2, '0');
    final mm = fixedMinute.toString().padLeft(2, '0');
    return 'الساعة $hh:$mm ${pm ? "م" : "ص"} • $dayLabel';
  }

  static String _fmtHour(int h) {
    final pm = h >= 12;
    var h12 = h % 12;
    if (h12 == 0) h12 = 12;
    return '$h12 ${pm ? "م" : "ص"}';
  }

  static String _arabicWeekday(int day) {
    switch (day) {
      case DateTime.saturday:
        return 'السبت';
      case DateTime.sunday:
        return 'الأحد';
      case DateTime.monday:
        return 'الإثنين';
      case DateTime.tuesday:
        return 'الثلاثاء';
      case DateTime.wednesday:
        return 'الأربعاء';
      case DateTime.thursday:
        return 'الخميس';
      case DateTime.friday:
        return 'الجمعة';
      default:
        return '';
    }
  }

  /// Checks whether this alarm should fire at [now] (evaluated once per minute/second tick).
  bool matchesTime(DateTime now, DateTime? lastFiredAt) {
    if (!enabled) return false;
    if (weekdays.isNotEmpty && !weekdays.contains(now.weekday)) return false;

    if (scheduleType == DhikrScheduleType.fixedTime) {
      if (now.hour != fixedHour || now.minute != fixedMinute) return false;
      if (lastFiredAt != null &&
          lastFiredAt.year == now.year &&
          lastFiredAt.month == now.month &&
          lastFiredAt.day == now.day &&
          lastFiredAt.hour == now.hour &&
          lastFiredAt.minute == now.minute) {
        return false;
      }
      return true;
    }

    // Interval mode within active hours
    final inHours = activeStartHour <= activeEndHour
        ? (now.hour >= activeStartHour && now.hour <= activeEndHour)
        : (now.hour >= activeStartHour || now.hour <= activeEndHour);
    if (!inHours) return false;

    if (lastFiredAt == null) {
      // Fire cleanly on aligned minute boundaries (e.g. :00, :30 for 30m interval)
      final minutesOfDay = now.hour * 60 + now.minute;
      return now.second <= 2 && (minutesOfDay % intervalMinutes == 0);
    }

    return now.difference(lastFiredAt).inMinutes >= intervalMinutes;
  }

  DhikrAudioAlarm copyWith({
    String? titleAr,
    String? dhikrText,
    String? audioId,
    DhikrScheduleType? scheduleType,
    int? intervalMinutes,
    int? activeStartHour,
    int? activeEndHour,
    int? fixedHour,
    int? fixedMinute,
    List<int>? weekdays,
    bool? enabled,
    double? volume,
  }) {
    return DhikrAudioAlarm(
      id: id,
      titleAr: titleAr ?? this.titleAr,
      dhikrText: dhikrText ?? this.dhikrText,
      audioId: audioId ?? this.audioId,
      scheduleType: scheduleType ?? this.scheduleType,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      activeStartHour: activeStartHour ?? this.activeStartHour,
      activeEndHour: activeEndHour ?? this.activeEndHour,
      fixedHour: fixedHour ?? this.fixedHour,
      fixedMinute: fixedMinute ?? this.fixedMinute,
      weekdays: weekdays ?? this.weekdays,
      enabled: enabled ?? this.enabled,
      volume: volume ?? this.volume,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleAr': titleAr,
        'dhikrText': dhikrText,
        'audioId': audioId,
        'scheduleType': scheduleType.name,
        'intervalMinutes': intervalMinutes,
        'activeStartHour': activeStartHour,
        'activeEndHour': activeEndHour,
        'fixedHour': fixedHour,
        'fixedMinute': fixedMinute,
        'weekdays': weekdays,
        'enabled': enabled,
        'volume': volume,
      };

  factory DhikrAudioAlarm.fromJson(Map<String, dynamic> json) {
    final rawDays = json['weekdays'];
    final days = <int>[];
    if (rawDays is List) {
      for (final d in rawDays) {
        if (d is num && d >= 1 && d <= 7) days.add(d.toInt());
      }
    }
    return DhikrAudioAlarm(
      id: (json['id'] ?? '') as String,
      titleAr: (json['titleAr'] ?? '') as String,
      dhikrText: (json['dhikrText'] ?? '') as String,
      audioId: (json['audioId'] ?? 'dhikr_salawat') as String,
      scheduleType: DhikrScheduleType.values
              .where((s) => s.name == json['scheduleType'])
              .firstOrNull ??
          DhikrScheduleType.interval,
      intervalMinutes: json['intervalMinutes'] is num
          ? (json['intervalMinutes'] as num).toInt().clamp(5, 360)
          : 30,
      activeStartHour: json['activeStartHour'] is num
          ? (json['activeStartHour'] as num).toInt().clamp(0, 23)
          : 8,
      activeEndHour: json['activeEndHour'] is num
          ? (json['activeEndHour'] as num).toInt().clamp(0, 23)
          : 23,
      fixedHour: json['fixedHour'] is num
          ? (json['fixedHour'] as num).toInt().clamp(0, 23)
          : 7,
      fixedMinute: json['fixedMinute'] is num
          ? (json['fixedMinute'] as num).toInt().clamp(0, 59)
          : 0,
      weekdays: days,
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      volume: json['volume'] is num
          ? (json['volume'] as num).toDouble().clamp(0.1, 1.0)
          : 0.85,
    );
  }
}
