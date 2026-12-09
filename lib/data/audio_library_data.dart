import '../models/alarm_models.dart';
import '../models/app_settings.dart';
import '../models/audio_track.dart';

/// Categorized built-in & downloadable Audio Library for Adhan, Prayer-Time Adhkar,
/// and Repeating Dhikr/Duas. Every track includes an offline harmonic fallback tone
/// and can also be downloaded once (or replaced with any local MP3/WAV file).
const List<AudioTrack> kDefaultAudioLibrary = [
  // --- 1. Adhan Reciters ---
  AudioTrack(
    id: 'adhan_makkah',
    titleAr: 'أذان الحرم المكي',
    subtitleAr: 'الشيخ علي أحمد ملا • قابل للتحميل أوفلاين',
    category: AudioCategory.adhan,
    downloadUrl: 'https://cdn.aladhan.com/audio/adhans/a1.mp3',
    builtInToneKey: 'adhan_chime',
  ),
  AudioTrack(
    id: 'adhan_madinah',
    titleAr: 'أذان المسجد النبوي',
    subtitleAr: 'المدينة المنورة • قابل للتحميل أوفلاين',
    category: AudioCategory.adhan,
    downloadUrl: 'https://cdn.aladhan.com/audio/adhans/a2.mp3',
    builtInToneKey: 'adhan_chime',
  ),
  AudioTrack(
    id: 'adhan_aqsa',
    titleAr: 'أذان المسجد الأقصى',
    subtitleAr: 'القدس الشريف • قابل للتحميل أوفلاين',
    category: AudioCategory.adhan,
    downloadUrl: 'https://cdn.aladhan.com/audio/adhans/a3.mp3',
    builtInToneKey: 'adhan_chime',
  ),
  AudioTrack(
    id: 'adhan_afasy',
    titleAr: 'أذان مشاري العفاسي',
    subtitleAr: 'صوت خاشع وواضح • قابل للتحميل أوفلاين',
    category: AudioCategory.adhan,
    downloadUrl: 'https://cdn.aladhan.com/audio/adhans/a4.mp3',
    builtInToneKey: 'adhan_chime',
  ),
  AudioTrack(
    id: 'adhan_fajr',
    titleAr: 'أذان الفجر الخاص',
    subtitleAr: 'الصلاة خير من النوم • قابل للتحميل أوفلاين',
    category: AudioCategory.adhan,
    downloadUrl: 'https://cdn.aladhan.com/audio/adhans/a9.mp3',
    builtInToneKey: 'adhan_chime',
  ),
  AudioTrack(
    id: 'adhan_takbir_offline',
    titleAr: 'تنبيه أذان هادئ (مدمج أوفلاين)',
    subtitleAr: 'نغمة روحانية هادئة تعمل فوراً بدون إنترنت',
    category: AudioCategory.adhan,
    isBuiltIn: true,
    builtInToneKey: 'adhan_chime',
  ),

  // --- 2. Prayer-Time Dedicated Audio Adhkar (Separate from Adhan) ---
  AudioTrack(
    id: 'prayer_after_adhan_dua',
    titleAr: 'دعاء ما بعد الأذان',
    subtitleAr: 'اللهم رب هذه الدعوة التامة والصلاة القائمة...',
    category: AudioCategory.prayerTimeDhikr,
    isBuiltIn: true,
    builtInToneKey: 'prayer_dhikr',
  ),
  AudioTrack(
    id: 'prayer_post_salah_adhkar',
    titleAr: 'أذكار ما بعد الصلاة المفروضة',
    subtitleAr: 'أستغفر الله (3) اللهم أنت السلام ومنك السلام...',
    category: AudioCategory.prayerTimeDhikr,
    isBuiltIn: true,
    builtInToneKey: 'prayer_dhikr',
  ),
  AudioTrack(
    id: 'prayer_prepare_reminder',
    titleAr: 'تذكير الاستعداد للوضوء والصلاة',
    subtitleAr: 'تنبيه صوتي لطيف قبل دخول وقت الصلاة',
    category: AudioCategory.prayerTimeDhikr,
    isBuiltIn: true,
    builtInToneKey: 'gentle',
  ),
  AudioTrack(
    id: 'prayer_iqamah_reminder',
    titleAr: 'تذكير قرب الإقامة والدعاء بين الأذان والإقامة',
    subtitleAr: 'الدعاء لا يُرد بين الأذان والإقامة',
    category: AudioCategory.prayerTimeDhikr,
    isBuiltIn: true,
    builtInToneKey: 'prayer_dhikr',
  ),

  // --- 3. Repeating Dhikr & Dua Audio Library ---
  AudioTrack(
    id: 'dhikr_salawat',
    titleAr: 'الصلاة على النبي ﷺ',
    subtitleAr: 'اللهم صلِّ وسلِّم وبارك على نبينا محمد ﷺ',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'gentle',
  ),
  AudioTrack(
    id: 'dhikr_istighfar',
    titleAr: 'الاستغفار',
    subtitleAr: 'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'gentle',
  ),
  AudioTrack(
    id: 'dhikr_tasbih',
    titleAr: 'سبحان الله وبحمده، سبحان الله العظيم',
    subtitleAr: 'كلمتان خفيفتان على اللسان ثقيلتان في الميزان',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'gentle',
  ),
  AudioTrack(
    id: 'dhikr_hawqalah',
    titleAr: 'لا حول ولا قوة إلا بالله',
    subtitleAr: 'كنز من كنوز الجنة',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'gentle',
  ),
  AudioTrack(
    id: 'dhikr_morning_audio',
    titleAr: 'تنبيه أذكار الصباح',
    subtitleAr: 'تذكير صوتي لبدء أذكار الصباح',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'prayer_dhikr',
  ),
  AudioTrack(
    id: 'dhikr_evening_audio',
    titleAr: 'تنبيه أذكار المساء',
    subtitleAr: 'تذكير صوتي لبدء أذكار المساء',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'prayer_dhikr',
  ),
  AudioTrack(
    id: 'dhikr_sleep_audio',
    titleAr: 'تنبيه أذكار النوم',
    subtitleAr: 'باسمك اللهم أموت وأحيا',
    category: AudioCategory.repeatingDhikr,
    isBuiltIn: true,
    builtInToneKey: 'gentle',
  ),
];

Map<PrayerId, PrayerAdhanConfig> defaultAdhanConfigs() {
  return const {
    PrayerId.fajr: PrayerAdhanConfig(
      enabled: true,
      audioId: 'adhan_fajr',
      volume: 1.0,
      preAdhanEnabled: true,
      preAdhanMinutes: 10,
      preAdhanAudioId: 'prayer_prepare_reminder',
    ),
    PrayerId.dhuhr: PrayerAdhanConfig(
      enabled: true,
      audioId: 'adhan_makkah',
      volume: 1.0,
      preAdhanEnabled: true,
      preAdhanMinutes: 10,
      preAdhanAudioId: 'prayer_prepare_reminder',
    ),
    PrayerId.asr: PrayerAdhanConfig(
      enabled: true,
      audioId: 'adhan_makkah',
      volume: 1.0,
      preAdhanEnabled: true,
      preAdhanMinutes: 10,
      preAdhanAudioId: 'prayer_prepare_reminder',
    ),
    PrayerId.maghrib: PrayerAdhanConfig(
      enabled: true,
      audioId: 'adhan_madinah',
      volume: 1.0,
      preAdhanEnabled: true,
      preAdhanMinutes: 10,
      preAdhanAudioId: 'prayer_prepare_reminder',
    ),
    PrayerId.isha: PrayerAdhanConfig(
      enabled: true,
      audioId: 'adhan_afasy',
      volume: 1.0,
      preAdhanEnabled: false,
      preAdhanMinutes: 10,
      preAdhanAudioId: 'prayer_prepare_reminder',
    ),
  };
}

List<PrayerTimeAudioReminder> defaultPrayerTimeReminders() {
  const allPrayers = [
    PrayerId.fajr,
    PrayerId.dhuhr,
    PrayerId.asr,
    PrayerId.maghrib,
    PrayerId.isha,
  ];
  return const [
    PrayerTimeAudioReminder(
      id: 'ptr_after_adhan_dua',
      titleAr: 'دعاء ما بعد الأذان',
      dhikrText:
          'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ وَالصَّلاَةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ...',
      audioId: 'prayer_after_adhan_dua',
      relation: PrayerOffsetRelation.afterAdhan,
      offsetMinutes: 3,
      prayers: allPrayers,
      enabled: true,
    ),
    PrayerTimeAudioReminder(
      id: 'ptr_post_salah',
      titleAr: 'أذكار ما بعد الصلاة',
      dhikrText:
          'أستغفر الله (ثلاثاً)، اللهم أنت السلام ومنك السلام تباركت يا ذا الجلال والإكرام.',
      audioId: 'prayer_post_salah_adhkar',
      relation: PrayerOffsetRelation.afterAdhan,
      offsetMinutes: 15,
      prayers: allPrayers,
      enabled: true,
    ),
    PrayerTimeAudioReminder(
      id: 'ptr_iqamah_dua',
      titleAr: 'الدعاء بين الأذان والإقامة',
      dhikrText: 'الدعاء لا يُرد بين الأذان والإقامة — اغتنم هذه اللحظات.',
      audioId: 'prayer_iqamah_reminder',
      relation: PrayerOffsetRelation.afterAdhan,
      offsetMinutes: 7,
      prayers: [PrayerId.fajr, PrayerId.maghrib],
      enabled: false,
    ),
  ];
}

List<DhikrAudioAlarm> defaultDhikrAudioAlarms() {
  return const [
    DhikrAudioAlarm(
      id: 'da_salawat_30m',
      titleAr: 'الصلاة على النبي ﷺ',
      dhikrText: 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ',
      audioId: 'dhikr_salawat',
      scheduleType: DhikrScheduleType.interval,
      intervalMinutes: 30,
      activeStartHour: 8,
      activeEndHour: 23,
      fixedHour: 8,
      fixedMinute: 0,
      weekdays: [],
      enabled: true,
    ),
    DhikrAudioAlarm(
      id: 'da_istighfar_60m',
      titleAr: 'الاستغفار المتكرر',
      dhikrText: 'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه',
      audioId: 'dhikr_istighfar',
      scheduleType: DhikrScheduleType.interval,
      intervalMinutes: 60,
      activeStartHour: 9,
      activeEndHour: 22,
      fixedHour: 9,
      fixedMinute: 0,
      weekdays: [],
      enabled: true,
    ),
    DhikrAudioAlarm(
      id: 'da_morning_fixed',
      titleAr: 'منبه أذكار الصباح',
      dhikrText: 'حان وقت أذكار الصباح — أصبحنا وأصبح الملك لله',
      audioId: 'dhikr_morning_audio',
      scheduleType: DhikrScheduleType.fixedTime,
      intervalMinutes: 60,
      activeStartHour: 6,
      activeEndHour: 22,
      fixedHour: 6,
      fixedMinute: 30,
      weekdays: [],
      enabled: true,
    ),
    DhikrAudioAlarm(
      id: 'da_evening_fixed',
      titleAr: 'منبه أذكار المساء',
      dhikrText: 'حان وقت أذكار المساء — أمسينا وأمسى الملك لله',
      audioId: 'dhikr_evening_audio',
      scheduleType: DhikrScheduleType.fixedTime,
      intervalMinutes: 60,
      activeStartHour: 6,
      activeEndHour: 22,
      fixedHour: 16,
      fixedMinute: 30,
      weekdays: [],
      enabled: true,
    ),
    DhikrAudioAlarm(
      id: 'da_friday_kahf',
      titleAr: 'تذكير يوم الجمعة وسورة الكهف',
      dhikrText: 'أكثروا من الصلاة على النبي ﷺ وقراءة سورة الكهف',
      audioId: 'dhikr_salawat',
      scheduleType: DhikrScheduleType.fixedTime,
      intervalMinutes: 60,
      activeStartHour: 8,
      activeEndHour: 22,
      fixedHour: 13,
      fixedMinute: 0,
      weekdays: [DateTime.friday],
      enabled: true,
    ),
  ];
}
