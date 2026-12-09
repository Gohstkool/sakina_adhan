enum PrayerId {
  fajr,
  sunrise,
  dhuhr,
  asr,
  maghrib,
  isha,
}

extension PrayerIdX on PrayerId {
  String get arabicName {
    switch (this) {
      case PrayerId.fajr:
        return 'الفجر';
      case PrayerId.sunrise:
        return 'الشروق';
      case PrayerId.dhuhr:
        return 'الظهر';
      case PrayerId.asr:
        return 'العصر';
      case PrayerId.maghrib:
        return 'المغرب';
      case PrayerId.isha:
        return 'العشاء';
    }
  }

  bool get isObligatory => this != PrayerId.sunrise;
}

enum PrayerAlertMode {
  fullAdhan,
  gentleTone,
  silent,
}

extension PrayerAlertModeX on PrayerAlertMode {
  String get arabicLabel {
    switch (this) {
      case PrayerAlertMode.fullAdhan:
        return 'أذان كامل';
      case PrayerAlertMode.gentleTone:
        return 'تنبيه خفيف';
      case PrayerAlertMode.silent:
        return 'صامت';
    }
  }

  PrayerAlertMode get next {
    const values = PrayerAlertMode.values;
    return values[(index + 1) % values.length];
  }
}

enum CalculationMethod {
  egyptian,
  ummAlQura,
  muslimWorldLeague,
  karachi,
  isna,
  kuwait,
  qatar,
}

extension CalculationMethodX on CalculationMethod {
  String get arabicName {
    switch (this) {
      case CalculationMethod.egyptian:
        return 'الهيئة المصرية العامة للمساحة';
      case CalculationMethod.ummAlQura:
        return 'أم القرى (مكة المكرمة)';
      case CalculationMethod.muslimWorldLeague:
        return 'رابطة العالم الإسلامي';
      case CalculationMethod.karachi:
        return 'جامعة العلوم الإسلامية (كراتشي)';
      case CalculationMethod.isna:
        return 'الجمعية الإسلامية لأمريكا الشمالية (ISNA)';
      case CalculationMethod.kuwait:
        return 'الكويت';
      case CalculationMethod.qatar:
        return 'قطر';
    }
  }
}

enum AsrMadhhab {
  shafii,
  hanafi,
}

extension AsrMadhhabX on AsrMadhhab {
  String get arabicName {
    switch (this) {
      case AsrMadhhab.shafii:
        return 'الجمهور (الشافعي / المالكي / الحنبلي)';
      case AsrMadhhab.hanafi:
        return 'الحنفي';
    }
  }
}

enum FloatingClockStyle {
  pill,
  circle,
  mini,
}

extension FloatingClockStyleX on FloatingClockStyle {
  String get arabicLabel {
    switch (this) {
      case FloatingClockStyle.pill:
        return 'كبسولة';
      case FloatingClockStyle.circle:
        return 'دائرة ساعة';
      case FloatingClockStyle.mini:
        return 'مصغّر';
    }
  }
}

class CityLocation {
  const CityLocation({
    required this.id,
    required this.nameAr,
    required this.countryAr,
    required this.latitude,
    required this.longitude,
    required this.timeZoneOffsetHours,
    required this.defaultMethod,
  });

  final String id;
  final String nameAr;
  final String countryAr;
  final double latitude;
  final double longitude;
  final double timeZoneOffsetHours;
  final CalculationMethod defaultMethod;

  String get displayName => '$nameAr، $countryAr';
}

class AppSettings {
  const AppSettings({
    required this.cityId,
    required this.calculationMethod,
    required this.asrMadhhab,
    required this.alertModes,
    required this.preAdhanMinutes,
    required this.globalMuted,
    required this.periodicDhikrEnabled,
    required this.periodicDhikrIntervalMinutes,
    required this.floatingClockEnabled,
    required this.floatingClockStyle,
    required this.floatingClockOpacity,
    required this.darkMode,
    required this.autoCheckUpdates,
    required this.githubOwner,
    required this.githubRepo,
  });

  final String cityId;
  final CalculationMethod calculationMethod;
  final AsrMadhhab asrMadhhab;
  final Map<PrayerId, PrayerAlertMode> alertModes;
  final int preAdhanMinutes;
  final bool globalMuted;
  final bool periodicDhikrEnabled;
  final int periodicDhikrIntervalMinutes;
  final bool floatingClockEnabled;
  final FloatingClockStyle floatingClockStyle;
  final double floatingClockOpacity;
  final bool darkMode;
  final bool autoCheckUpdates;
  final String githubOwner;
  final String githubRepo;

  factory AppSettings.defaults({
    required String defaultGithubOwner,
    required String defaultGithubRepo,
  }) {
    return AppSettings(
      cityId: 'cairo',
      calculationMethod: CalculationMethod.egyptian,
      asrMadhhab: AsrMadhhab.shafii,
      alertModes: const {
        PrayerId.fajr: PrayerAlertMode.fullAdhan,
        PrayerId.dhuhr: PrayerAlertMode.fullAdhan,
        PrayerId.asr: PrayerAlertMode.fullAdhan,
        PrayerId.maghrib: PrayerAlertMode.fullAdhan,
        PrayerId.isha: PrayerAlertMode.fullAdhan,
      },
      preAdhanMinutes: 10,
      globalMuted: false,
      periodicDhikrEnabled: true,
      periodicDhikrIntervalMinutes: 45,
      floatingClockEnabled: true,
      floatingClockStyle: FloatingClockStyle.pill,
      floatingClockOpacity: 0.94,
      darkMode: false,
      autoCheckUpdates: true,
      githubOwner: defaultGithubOwner,
      githubRepo: defaultGithubRepo,
    );
  }

  AppSettings copyWith({
    String? cityId,
    CalculationMethod? calculationMethod,
    AsrMadhhab? asrMadhhab,
    Map<PrayerId, PrayerAlertMode>? alertModes,
    int? preAdhanMinutes,
    bool? globalMuted,
    bool? periodicDhikrEnabled,
    int? periodicDhikrIntervalMinutes,
    bool? floatingClockEnabled,
    FloatingClockStyle? floatingClockStyle,
    double? floatingClockOpacity,
    bool? darkMode,
    bool? autoCheckUpdates,
    String? githubOwner,
    String? githubRepo,
  }) {
    return AppSettings(
      cityId: cityId ?? this.cityId,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      asrMadhhab: asrMadhhab ?? this.asrMadhhab,
      alertModes: alertModes ?? this.alertModes,
      preAdhanMinutes: preAdhanMinutes ?? this.preAdhanMinutes,
      globalMuted: globalMuted ?? this.globalMuted,
      periodicDhikrEnabled: periodicDhikrEnabled ?? this.periodicDhikrEnabled,
      periodicDhikrIntervalMinutes:
          periodicDhikrIntervalMinutes ?? this.periodicDhikrIntervalMinutes,
      floatingClockEnabled: floatingClockEnabled ?? this.floatingClockEnabled,
      floatingClockStyle: floatingClockStyle ?? this.floatingClockStyle,
      floatingClockOpacity: floatingClockOpacity ?? this.floatingClockOpacity,
      darkMode: darkMode ?? this.darkMode,
      autoCheckUpdates: autoCheckUpdates ?? this.autoCheckUpdates,
      githubOwner: githubOwner ?? this.githubOwner,
      githubRepo: githubRepo ?? this.githubRepo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cityId': cityId,
      'calculationMethod': calculationMethod.name,
      'asrMadhhab': asrMadhhab.name,
      'alertModes': {
        for (final entry in alertModes.entries) entry.key.name: entry.value.name,
      },
      'preAdhanMinutes': preAdhanMinutes,
      'globalMuted': globalMuted,
      'periodicDhikrEnabled': periodicDhikrEnabled,
      'periodicDhikrIntervalMinutes': periodicDhikrIntervalMinutes,
      'floatingClockEnabled': floatingClockEnabled,
      'floatingClockStyle': floatingClockStyle.name,
      'floatingClockOpacity': floatingClockOpacity,
      'darkMode': darkMode,
      'autoCheckUpdates': autoCheckUpdates,
      'githubOwner': githubOwner,
      'githubRepo': githubRepo,
    };
  }

  factory AppSettings.fromJson(
    Map<String, dynamic> json, {
    required AppSettings fallback,
  }) {
    final rawModes = json['alertModes'];
    final parsedModes = Map<PrayerId, PrayerAlertMode>.from(fallback.alertModes);
    if (rawModes is Map) {
      for (final entry in rawModes.entries) {
        final prayer = PrayerId.values
            .where((p) => p.name == entry.key)
            .firstOrNull;
        final mode = PrayerAlertMode.values
            .where((m) => m.name == entry.value)
            .firstOrNull;
        if (prayer != null && mode != null) {
          parsedModes[prayer] = mode;
        }
      }
    }

    return AppSettings(
      cityId: json['cityId'] is String ? json['cityId'] as String : fallback.cityId,
      calculationMethod: CalculationMethod.values
              .where((e) => e.name == json['calculationMethod'])
              .firstOrNull ??
          fallback.calculationMethod,
      asrMadhhab: AsrMadhhab.values
              .where((e) => e.name == json['asrMadhhab'])
              .firstOrNull ??
          fallback.asrMadhhab,
      alertModes: parsedModes,
      preAdhanMinutes: (json['preAdhanMinutes'] is num)
          ? (json['preAdhanMinutes'] as num).toInt().clamp(0, 45)
          : fallback.preAdhanMinutes,
      globalMuted: json['globalMuted'] is bool
          ? json['globalMuted'] as bool
          : fallback.globalMuted,
      periodicDhikrEnabled: json['periodicDhikrEnabled'] is bool
          ? json['periodicDhikrEnabled'] as bool
          : fallback.periodicDhikrEnabled,
      periodicDhikrIntervalMinutes: (json['periodicDhikrIntervalMinutes'] is num)
          ? (json['periodicDhikrIntervalMinutes'] as num).toInt().clamp(10, 180)
          : fallback.periodicDhikrIntervalMinutes,
      floatingClockEnabled: json['floatingClockEnabled'] is bool
          ? json['floatingClockEnabled'] as bool
          : fallback.floatingClockEnabled,
      floatingClockStyle: FloatingClockStyle.values
              .where((e) => e.name == json['floatingClockStyle'])
              .firstOrNull ??
          fallback.floatingClockStyle,
      floatingClockOpacity: (json['floatingClockOpacity'] is num)
          ? (json['floatingClockOpacity'] as num).toDouble().clamp(0.35, 1.0)
          : fallback.floatingClockOpacity,
      darkMode: json['darkMode'] is bool
          ? json['darkMode'] as bool
          : fallback.darkMode,
      autoCheckUpdates: json['autoCheckUpdates'] is bool
          ? json['autoCheckUpdates'] as bool
          : fallback.autoCheckUpdates,
      githubOwner: json['githubOwner'] is String && (json['githubOwner'] as String).isNotEmpty
          ? json['githubOwner'] as String
          : fallback.githubOwner,
      githubRepo: json['githubRepo'] is String && (json['githubRepo'] as String).isNotEmpty
          ? json['githubRepo'] as String
          : fallback.githubRepo,
    );
  }
}
