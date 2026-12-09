import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../core/prayer_calculator.dart';
import '../core/storage_service.dart';
import '../data/adhkar_data.dart';
import '../data/cities_data.dart';
import '../models/app_settings.dart';
import '../models/dhikr_item.dart';
import '../models/release_info.dart';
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
    DateTime Function()? nowProvider,
    this.enableTimers = true,
  })  : _storage = storage ?? StorageService(),
        _updateService = updateService ?? UpdateService(),
        _overlayBridge = overlayBridge ?? const FloatingOverlayBridge(),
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
  int _periodicDhikrIndex = 0;
  DateTime? _lastPeriodicDhikrAt;
  String? _lastTriggeredPrayerKey;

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
      _recalculateSchedule();
    } else {
      _nextPrayer = PrayerCalculator.nextPrayer(
        now: now,
        today: _todaySchedule,
        tomorrow: _tomorrowSchedule,
        yesterday: _yesterdaySchedule,
      );
    }

    _checkPrayerAlerts(now);
    _checkPeriodicDhikr(now);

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

  void _checkPrayerAlerts(DateTime now) {
    if (_settings.globalMuted) return;
    for (final entry in _todaySchedule.obligatoryEntries) {
      final mode = _settings.alertModes[entry.id] ?? PrayerAlertMode.fullAdhan;
      if (mode == PrayerAlertMode.silent) continue;

      final diffSec = now.difference(entry.time).inSeconds;
      final exactKey = '${entry.time.toIso8601String()}_adhan';
      if (diffSec >= 0 && diffSec <= 2 && _lastTriggeredPrayerKey != exactKey) {
        _lastTriggeredPrayerKey = exactKey;
        showAlertBanner(
          title: 'حان الآن موعد صلاة ${entry.id.arabicName}',
          message: mode == PrayerAlertMode.fullAdhan
              ? 'حيّ على الصلاة — حيّ على الفلاح'
              : 'تنبيه خفيف بدخول وقت صلاة ${entry.id.arabicName}',
          isPrayerAlert: true,
        );
      }

      if (_settings.preAdhanMinutes > 0) {
        final preTime =
            entry.time.subtract(Duration(minutes: _settings.preAdhanMinutes));
        final preDiff = now.difference(preTime).inSeconds;
        final preKey = '${entry.time.toIso8601String()}_pre';
        if (preDiff >= 0 && preDiff <= 2 && _lastTriggeredPrayerKey != preKey) {
          _lastTriggeredPrayerKey = preKey;
          showAlertBanner(
            title: 'قرب موعد صلاة ${entry.id.arabicName}',
            message:
                'متبقي ${_settings.preAdhanMinutes} دقائق على الأذان — استعد للوضوء',
            isPrayerAlert: true,
          );
        }
      }
    }
  }

  void _checkPeriodicDhikr(DateTime now) {
    if (!_settings.periodicDhikrEnabled) return;
    _lastPeriodicDhikrAt ??= now;
    final elapsed = now.difference(_lastPeriodicDhikrAt!);
    if (elapsed.inMinutes >= _settings.periodicDhikrIntervalMinutes) {
      _lastPeriodicDhikrAt = now;
      triggerGentleDhikrNow();
    }
  }

  void triggerGentleDhikrNow() {
    final text =
        kPeriodicGentleAdhkar[_periodicDhikrIndex % kPeriodicGentleAdhkar.length];
    _periodicDhikrIndex++;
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

  // --- Settings Mutations ---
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
    final nextMap = Map<PrayerId, PrayerAlertMode>.from(_settings.alertModes)
      ..[prayer] = current.next;
    await _updateSettings(_settings.copyWith(alertModes: nextMap));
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

  /// Allows testing the update notification UI offline before connecting a repo.
  void simulateUpdateNotification() {
    final mockRelease = ReleaseInfo(
      tagName: 'v1.1.0',
      version: '1.1.0',
      title: 'تحديث سكينة v1.1.0',
      notes: '• تحسين دقة الزر العائم\n• إضافة أذكار جديدة\n• تحسين سرعة التشغيل',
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
          name: 'sakina-windows.zip',
          downloadUrl: 'https://github.com/example/releases/sakina-windows.zip',
          sizeBytes: 14 * 1024 * 1024,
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
    _updateService.dispose();
    super.dispose();
  }
}
