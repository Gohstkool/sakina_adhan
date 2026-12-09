import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../core/prayer_calculator.dart';
import '../core/storage_service.dart';
import '../data/adhkar_data.dart';
import '../data/audio_library_data.dart';
import '../data/cities_data.dart';
import '../models/alarm_models.dart';
import '../models/app_settings.dart';
import '../models/audio_track.dart';
import '../models/dhikr_item.dart';
import '../models/release_info.dart';
import '../services/audio_service.dart';
import '../services/floating_overlay_bridge.dart';
import '../services/update_service.dart';

class ActiveAlertBanner {
  const ActiveAlertBanner({
    required this.title,
    required this.message,
    required this.isPrayerAlert,
  });

  final String title;
  final String message;
  final bool isPrayerAlert;
}

class SakinaController extends ChangeNotifier {
  SakinaController({
    StorageService? storage,
    UpdateService? updateService,
    FloatingOverlayBridge? overlayBridge,
    AudioService? audioService,
    DateTime Function()? nowProvider,
    this.enableTimers = true,
  })  : _storage = storage ?? StorageService(),
        _updateService = updateService ?? UpdateService(),
        _overlayBridge = overlayBridge ?? const FloatingOverlayBridge(),
        _audioService = audioService ?? AudioService(),
        _nowProvider = nowProvider ?? DateTime.now,
        _settings = AppSettings.defaults(
          defaultGithubOwner: AppConfig.defaultGithubOwner,
          defaultGithubRepo: AppConfig.defaultGithubRepo,
        ) {
    _recalculateSchedule();
    _initAdhkarCounters();
  }

  final StorageService _storage;
  final UpdateService _updateService;
  final FloatingOverlayBridge _overlayBridge;
  final AudioService _audioService;
  final DateTime Function() _nowProvider;
  final bool enableTimers;

  AppSettings _settings;
  late DailyPrayerSchedule _todaySchedule;
  late DailyPrayerSchedule _tomorrowSchedule;
  late DailyPrayerSchedule _yesterdaySchedule;
  late NextPrayerInfo _nextPrayer;

  final Map<String, int> _dhikrRemaining = {};
  int _quickTasbihCount = 0;

  UpdateCheckResult _updateResult = const UpdateCheckResult(
    status: UpdateCheckStatus.idle,
  );
  bool _updateBannerDismissed = false;
  bool _nativeOverlayActive = false;

  ActiveAlertBanner? _activeBanner;
  String? _playingTrackId;
  final Set<String> _downloadingTrackIds = {};

  int _periodicDhikrIndex = 0;
  final Set<String> _firedEventKeys = {};
  final Map<String, DateTime> _lastDhikrAlarmFiredAt = {};

  Timer? _clockTimer;
  Timer? _updateTimer;
  Timer? _bannerDismissTimer;

  // --- Public getters ---
  AppSettings get settings => _settings;
  CityLocation get currentCity => cityById(_settings.cityId);
  DailyPrayerSchedule get todaySchedule => _todaySchedule;
  NextPrayerInfo get nextPrayer => _nextPrayer;
  UpdateCheckResult get updateResult => _updateResult;
  bool get showUpdateBanner =>
      _updateResult.status == UpdateCheckStatus.updateAvailable &&
      !_updateBannerDismissed;
  bool get nativeOverlayActive => _nativeOverlayActive;
  bool get isNativeAndroidOverlayAvailable =>
      _overlayBridge.isNativeAndroidOverlayAvailable;
  ActiveAlertBanner? get activeBanner => _activeBanner;
  int get quickTasbihCount => _quickTasbihCount;
  bool get isUrgentCountdown => _nextPrayer.remaining.inMinutes < 10;
  String? get playingTrackId => _playingTrackId;
  bool isDownloadingTrack(String id) => _downloadingTrackIds.contains(id);

  /// Full merged Audio Library (built-in/downloadable catalog + user custom tracks).
  List<AudioTrack> get allAudioTracks {
    final merged = kDefaultAudioLibrary.map((track) {
      final savedPath = _settings.downloadedTrackPaths[track.id] ??
          _audioService.existingLocalPath(track.id);
      if (savedPath != null) {
        return track.copyWith(localFilePath: savedPath);
      }
      return track;
    }).toList();
    merged.addAll(_settings.customAudioTracks);
    return merged;
  }

  List<AudioTrack> tracksForCategory(AudioCategory category) =>
      allAudioTracks.where((t) => t.category == category).toList();

  AudioTrack trackById(String id) {
    return allAudioTracks.firstWhere(
      (t) => t.id == id,
      orElse: () => kDefaultAudioLibrary.first,
    );
  }

  Future<void> initialize() async {
    _settings = await _storage.loadSettings(_settings);
    _recalculateSchedule();
    notifyListeners();

    if (enableTimers) {
      _clockTimer?.cancel();
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());

      if (_settings.autoCheckUpdates) {
        unawaited(checkForUpdates(silent: true));
        _updateTimer?.cancel();
        _updateTimer = Timer.periodic(
          AppConfig.autoUpdateCheckInterval,
          (_) => unawaited(checkForUpdates(silent: true)),
        );
      }
    }
  }

  void _initAdhkarCounters() {
    for (final item in kAdhkarCatalog) {
      _dhikrRemaining[item.id] = item.targetCount;
    }
  }

  int remainingForDhikr(DhikrItem item) =>
      _dhikrRemaining[item.id] ?? item.targetCount;

  void decrementDhikr(DhikrItem item) {
    final current = remainingForDhikr(item);
    _dhikrRemaining[item.id] = current > 0 ? current - 1 : item.targetCount;
    notifyListeners();
  }

  void resetAdhkarCategory(DhikrCategory category) {
    for (final item in kAdhkarCatalog.where((d) => d.category == category)) {
      _dhikrRemaining[item.id] = item.targetCount;
    }
    notifyListeners();
  }

  void incrementQuickTasbih() {
    _quickTasbihCount++;
    notifyListeners();
  }

  void resetQuickTasbih() {
    _quickTasbihCount = 0;
    notifyListeners();
  }

  void _recalculateSchedule() {
    final now = _nowProvider();
    final city = currentCity;
    _todaySchedule = PrayerCalculator.calculateForDate(
      date: now,
      latitude: city.latitude,
      longitude: city.longitude,
      timeZoneOffsetHours: city.timeZoneOffsetHours,
      method: _settings.calculationMethod,
      madhhab: _settings.asrMadhhab,
    );
    _tomorrowSchedule = PrayerCalculator.calculateForDate(
      date: now.add(const Duration(days: 1)),
      latitude: city.latitude,
      longitude: city.longitude,
      timeZoneOffsetHours: city.timeZoneOffsetHours,
      method: _settings.calculationMethod,
      madhhab: _settings.asrMadhhab,
    );
    _yesterdaySchedule = PrayerCalculator.calculateForDate(
      date: now.subtract(const Duration(days: 1)),
      latitude: city.latitude,
      longitude: city.longitude,
      timeZoneOffsetHours: city.timeZoneOffsetHours,
      method: _settings.calculationMethod,
      madhhab: _settings.asrMadhhab,
    );
    _nextPrayer = PrayerCalculator.nextPrayer(
      now: now,
      today: _todaySchedule,
      tomorrow: _tomorrowSchedule,
      yesterday: _yesterdaySchedule,
    );
  }

  void _onTick() {
    final now = _nowProvider();
    if (now.day != _todaySchedule.date.day) {
      _firedEventKeys.clear();
      _recalculateSchedule();
    } else {
      _nextPrayer = PrayerCalculator.nextPrayer(
        now: now,
        today: _todaySchedule,
        tomorrow: _tomorrowSchedule,
        yesterday: _yesterdaySchedule,
      );
    }

    evaluateAlarmsAt(now);

    if (_nativeOverlayActive) {
      unawaited(
        _overlayBridge.updateOverlay(
          prayerName: _nextPrayer.prayer.arabicName,
          countdownText: formatCountdown(_nextPrayer.remaining),
          opacity: _settings.floatingClockOpacity,
          urgent: isUrgentCountdown,
        ),
      );
    }

    notifyListeners();
  }

  /// Evaluates all 3 independent alarm engines at [now] (exposed for deterministic unit tests).
  void evaluateAlarmsAt(DateTime now) {
    if (_settings.globalMuted) return;

    // --- ENGINE 1: Separate Adhan Entry Alarm (per prayer) ---
    for (final entry in _todaySchedule.obligatoryEntries) {
      final cfg = _settings.adhanConfigs[entry.id];
      if (cfg == null || !cfg.enabled) continue;

      final diffSec = now.difference(entry.time).inSeconds;
      final adhanKey = '${entry.time.toIso8601String()}_adhan_${entry.id.name}';
      if (diffSec >= 0 && diffSec <= 2 && !_firedEventKeys.contains(adhanKey)) {
        _firedEventKeys.add(adhanKey);
        final track = trackById(cfg.audioId);
        unawaited(playTrack(track, volume: cfg.volume));
        showAlertBanner(
          title: 'دخول وقت صلاة ${entry.id.arabicName} — ${track.titleAr}',
          message: 'حيّ على الصلاة — حيّ على الفلاح',
          isPrayerAlert: true,
        );
      }

      if (cfg.preAdhanEnabled && cfg.preAdhanMinutes > 0) {
        final preTime =
            entry.time.subtract(Duration(minutes: cfg.preAdhanMinutes));
        final preDiff = now.difference(preTime).inSeconds;
        final preKey = '${entry.time.toIso8601String()}_preadhan_${entry.id.name}';
        if (preDiff >= 0 && preDiff <= 2 && !_firedEventKeys.contains(preKey)) {
          _firedEventKeys.add(preKey);
          final track = trackById(cfg.preAdhanAudioId);
          unawaited(playTrack(track, volume: cfg.volume));
          showAlertBanner(
            title: 'تنبيه قبل أذان ${entry.id.arabicName}',
            message: 'متبقي ${cfg.preAdhanMinutes} دقائق على الأذان — استعد للصلاة',
            isPrayerAlert: true,
          );
        }
      }
    }

    // --- ENGINE 2: Independent Prayer-Time Audio Adhkar Reminders ---
    for (final reminder in _settings.prayerTimeReminders) {
      if (!reminder.enabled) continue;
      for (final entry in _todaySchedule.obligatoryEntries) {
        if (!reminder.prayers.contains(entry.id)) continue;
        final targetTime = reminder.relation == PrayerOffsetRelation.beforeAdhan
            ? entry.time.subtract(Duration(minutes: reminder.offsetMinutes))
            : entry.time.add(Duration(minutes: reminder.offsetMinutes));
        final diffSec = now.difference(targetTime).inSeconds;
        final key =
            '${entry.time.toIso8601String()}_ptr_${reminder.id}_${entry.id.name}';
        if (diffSec >= 0 && diffSec <= 2 && !_firedEventKeys.contains(key)) {
          _firedEventKeys.add(key);
          final track = trackById(reminder.audioId);
          unawaited(playTrack(track, volume: reminder.volume));
          showAlertBanner(
            title: '${reminder.titleAr} (${entry.id.arabicName})',
            message: reminder.dhikrText,
            isPrayerAlert: true,
          );
        }
      }
    }

    // --- ENGINE 3: Multiple Custom Repeating & Scheduled Dhikr Audio Alarms ---
    for (final alarm in _settings.dhikrAudioAlarms) {
      if (!alarm.enabled) continue;
      final lastFired = _lastDhikrAlarmFiredAt[alarm.id];
      if (alarm.matchesTime(now, lastFired)) {
        _lastDhikrAlarmFiredAt[alarm.id] = now;
        final track = trackById(alarm.audioId);
        unawaited(playTrack(track, volume: alarm.volume));
        showAlertBanner(
          title: alarm.titleAr,
          message: alarm.dhikrText,
          isPrayerAlert: false,
        );
      }
    }
  }

  // --- Audio Playback & Library Management ---
  Future<void> playTrack(AudioTrack track, {double volume = 1.0}) async {
    _playingTrackId = track.id;
    notifyListeners();
    await _audioService.playTrack(track, volume: volume);
  }

  Future<void> stopAudio() async {
    _playingTrackId = null;
    await _audioService.stop();
    notifyListeners();
  }

  Future<bool> downloadAudioTrack(AudioTrack track) async {
    if (_downloadingTrackIds.contains(track.id)) return false;
    _downloadingTrackIds.add(track.id);
    notifyListeners();
    try {
      final path = await _audioService.downloadTrack(track);
      if (path != null) {
        final nextMap = Map<String, String>.from(_settings.downloadedTrackPaths)
          ..[track.id] = path;
        await _updateSettings(_settings.copyWith(downloadedTrackPaths: nextMap));
        return true;
      }
      return false;
    } finally {
      _downloadingTrackIds.remove(track.id);
      notifyListeners();
    }
  }

  Future<AudioTrack?> importCustomAudioTrack({
    required AudioCategory category,
  }) async {
    final picked = await _audioService.pickCustomAudioFile();
    if (picked == null) return null;
    final track = AudioTrack(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      titleAr: picked.name,
      subtitleAr: 'ملف صوتي مضاف من جهازك',
      category: category,
      localFilePath: picked.path,
      isUserCustom: true,
      builtInToneKey: category == AudioCategory.adhan ? 'adhan_chime' : 'gentle',
    );
    final updated = List<AudioTrack>.from(_settings.customAudioTracks)..add(track);
    await _updateSettings(_settings.copyWith(customAudioTracks: updated));
    return track;
  }

  Future<void> addCustomAudioPath({
    required String titleAr,
    required String localPath,
    required AudioCategory category,
  }) async {
    final track = AudioTrack(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      titleAr: titleAr.trim(),
      subtitleAr: 'ملف صوتي محلي مضاف من جهازك',
      category: category,
      localFilePath: localPath.trim(),
      isUserCustom: true,
      builtInToneKey: category == AudioCategory.adhan ? 'adhan_chime' : 'gentle',
    );
    final updated = List<AudioTrack>.from(_settings.customAudioTracks)..add(track);
    await _updateSettings(_settings.copyWith(customAudioTracks: updated));
  }

  Future<void> deleteCustomAudioTrack(String trackId) async {
    final updated = _settings.customAudioTracks
        .where((t) => t.id != trackId)
        .toList();
    await _updateSettings(_settings.copyWith(customAudioTracks: updated));
  }

  // --- Engine 1 Mutations: Adhan Entry Alarms ---
  Future<void> updatePrayerAdhanConfig(
    PrayerId prayer,
    PrayerAdhanConfig config,
  ) async {
    final nextMap = Map<PrayerId, PrayerAdhanConfig>.from(_settings.adhanConfigs)
      ..[prayer] = config;
    await _updateSettings(_settings.copyWith(adhanConfigs: nextMap));
  }

  // --- Engine 2 Mutations: Prayer-Time Audio Adhkar ---
  Future<void> upsertPrayerTimeReminder(PrayerTimeAudioReminder reminder) async {
    final list = List<PrayerTimeAudioReminder>.from(_settings.prayerTimeReminders);
    final idx = list.indexWhere((r) => r.id == reminder.id);
    if (idx >= 0) {
      list[idx] = reminder;
    } else {
      list.add(reminder);
    }
    await _updateSettings(_settings.copyWith(prayerTimeReminders: list));
  }

  Future<void> deletePrayerTimeReminder(String id) async {
    final list =
        _settings.prayerTimeReminders.where((r) => r.id != id).toList();
    await _updateSettings(_settings.copyWith(prayerTimeReminders: list));
  }

  // --- Engine 3 Mutations: Custom Repeating Dhikr Audio Alarms ---
  Future<void> upsertDhikrAudioAlarm(DhikrAudioAlarm alarm) async {
    final list = List<DhikrAudioAlarm>.from(_settings.dhikrAudioAlarms);
    final idx = list.indexWhere((a) => a.id == alarm.id);
    if (idx >= 0) {
      list[idx] = alarm;
    } else {
      list.add(alarm);
    }
    await _updateSettings(_settings.copyWith(dhikrAudioAlarms: list));
  }

  Future<void> deleteDhikrAudioAlarm(String id) async {
    final list = _settings.dhikrAudioAlarms.where((a) => a.id != id).toList();
    await _updateSettings(_settings.copyWith(dhikrAudioAlarms: list));
  }

  void triggerGentleDhikrNow() {
    final text =
        kPeriodicGentleAdhkar[_periodicDhikrIndex % kPeriodicGentleAdhkar.length];
    _periodicDhikrIndex++;
    unawaited(playTrack(trackById('dhikr_salawat'), volume: 0.8));
    showAlertBanner(
      title: 'تذكير لطيف بالأذكار',
      message: text,
      isPrayerAlert: false,
    );
  }

  void showAlertBanner({
    required String title,
    required String message,
    required bool isPrayerAlert,
  }) {
    _activeBanner = ActiveAlertBanner(
      title: title,
      message: message,
      isPrayerAlert: isPrayerAlert,
    );
    _bannerDismissTimer?.cancel();
    _bannerDismissTimer = Timer(const Duration(seconds: 7), dismissAlertBanner);
    notifyListeners();
  }

  void dismissAlertBanner() {
    if (_activeBanner == null) return;
    _activeBanner = null;
    notifyListeners();
  }

  // --- General Settings Mutations ---
  Future<void> _updateSettings(AppSettings updated) async {
    _settings = updated;
    _recalculateSchedule();
    notifyListeners();
    await _storage.saveSettings(updated);
  }

  Future<void> setCity(String cityId) async {
    final city = cityById(cityId);
    await _updateSettings(
      _settings.copyWith(
        cityId: city.id,
        calculationMethod: city.defaultMethod,
      ),
    );
  }

  Future<void> setCalculationMethod(CalculationMethod method) =>
      _updateSettings(_settings.copyWith(calculationMethod: method));

  Future<void> setAsrMadhhab(AsrMadhhab madhhab) =>
      _updateSettings(_settings.copyWith(asrMadhhab: madhhab));

  Future<void> cyclePrayerAlertMode(PrayerId prayer) async {
    final current = _settings.alertModes[prayer] ?? PrayerAlertMode.fullAdhan;
    final nextMode = current.next;
    final nextMap = Map<PrayerId, PrayerAlertMode>.from(_settings.alertModes)
      ..[prayer] = nextMode;
    final adhanCfg = _settings.adhanConfigs[prayer] ??
        defaultAdhanConfigs()[PrayerId.dhuhr]!;
    final nextAdhan = Map<PrayerId, PrayerAdhanConfig>.from(_settings.adhanConfigs)
      ..[prayer] = adhanCfg.copyWith(enabled: nextMode != PrayerAlertMode.silent);
    await _updateSettings(
      _settings.copyWith(alertModes: nextMap, adhanConfigs: nextAdhan),
    );
  }

  Future<void> setPreAdhanMinutes(int minutes) =>
      _updateSettings(_settings.copyWith(preAdhanMinutes: minutes));

  Future<void> toggleGlobalMute() =>
      _updateSettings(_settings.copyWith(globalMuted: !_settings.globalMuted));

  Future<void> setPeriodicDhikrEnabled(bool enabled) =>
      _updateSettings(_settings.copyWith(periodicDhikrEnabled: enabled));

  Future<void> setPeriodicDhikrInterval(int minutes) => _updateSettings(
        _settings.copyWith(periodicDhikrIntervalMinutes: minutes),
      );

  Future<void> setFloatingClockEnabled(bool enabled) =>
      _updateSettings(_settings.copyWith(floatingClockEnabled: enabled));

  Future<void> setFloatingClockStyle(FloatingClockStyle style) =>
      _updateSettings(_settings.copyWith(floatingClockStyle: style));

  Future<void> setFloatingClockOpacity(double opacity) =>
      _updateSettings(_settings.copyWith(floatingClockOpacity: opacity));

  Future<void> toggleDarkMode() =>
      _updateSettings(_settings.copyWith(darkMode: !_settings.darkMode));

  Future<void> setAutoCheckUpdates(bool enabled) =>
      _updateSettings(_settings.copyWith(autoCheckUpdates: enabled));

  Future<void> setGithubRepository({
    required String owner,
    required String repo,
  }) =>
      _updateSettings(
        _settings.copyWith(
          githubOwner: owner.trim(),
          githubRepo: repo.trim(),
        ),
      );

  // --- Native Android System-Wide Floating Clock ---
  Future<bool> toggleNativeAndroidOverlay() async {
    if (!isNativeAndroidOverlayAvailable) return false;
    if (_nativeOverlayActive) {
      await _overlayBridge.hideOverlay();
      _nativeOverlayActive = false;
      notifyListeners();
      return false;
    }

    final permitted = await _overlayBridge.hasOverlayPermission();
    if (!permitted) {
      await _overlayBridge.requestOverlayPermission();
      return false;
    }

    final started = await _overlayBridge.showOverlay(
      prayerName: _nextPrayer.prayer.arabicName,
      countdownText: formatCountdown(_nextPrayer.remaining),
      opacity: _settings.floatingClockOpacity,
      urgent: isUrgentCountdown,
    );
    _nativeOverlayActive = started;
    notifyListeners();
    return started;
  }

  // --- GitHub Releases Auto-Update ---
  Future<UpdateCheckResult> checkForUpdates({bool silent = false}) async {
    if (!silent) {
      _updateResult = const UpdateCheckResult(status: UpdateCheckStatus.checking);
      notifyListeners();
    }

    final result = await _updateService.checkLatestRelease(
      owner: _settings.githubOwner,
      repo: _settings.githubRepo,
    );
    _updateResult = result;
    if (result.status == UpdateCheckStatus.updateAvailable) {
      _updateBannerDismissed = false;
    }
    notifyListeners();
    return result;
  }

  void simulateUpdateNotification() {
    final mockRelease = ReleaseInfo(
      tagName: 'v2.1.0',
      version: '2.1.0',
      title: 'تحديث سكينة v2.1.0',
      notes: '• أصوات مؤذنين جديدة\n• تحسين جدول منبهات الأذكار الصوتية',
      htmlUrl:
          'https://github.com/${_settings.githubOwner}/${_settings.githubRepo}/releases/latest',
      publishedAt: _nowProvider(),
      assets: const [
        ReleaseAsset(
          name: 'sakina-android.apk',
          downloadUrl: 'https://github.com/example/releases/sakina-android.apk',
          sizeBytes: 18 * 1024 * 1024,
        ),
        ReleaseAsset(
          name: 'sakina-windows-32bit.exe',
          downloadUrl:
              'https://github.com/example/releases/sakina-windows-32bit.exe',
          sizeBytes: 60 * 1024,
        ),
      ],
    );

    _updateResult = UpdateCheckResult(
      status: UpdateCheckStatus.updateAvailable,
      release: mockRelease,
      platformAsset: mockRelease.assetForPlatform(UpdateService.currentPlatformKey()),
    );
    _updateBannerDismissed = false;
    notifyListeners();
  }

  void dismissUpdateBanner() {
    _updateBannerDismissed = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _updateTimer?.cancel();
    _bannerDismissTimer?.cancel();
    _audioService.dispose();
    _updateService.dispose();
    super.dispose();
  }
}
