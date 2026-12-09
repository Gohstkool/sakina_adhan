/// Application-wide constants and release update configuration.
class AppConfig {
  const AppConfig._();

  static const String appName = 'سكينة';
  static const String appSubtitle = 'منبه الأذان والأذكار';

  /// Keep in sync with pubspec.yaml `version` (semantic version without build number).
  static const String currentVersion = '1.0.0';

  /// Default GitHub repository used for automatic update checks via GitHub Releases.
  /// Users can also override this inside Settings to point to their own fork/repo.
  static const String defaultGithubOwner = 'Gohstkool';
  static const String defaultGithubRepo = 'sakina_adhan';

  /// How often the app checks GitHub Releases automatically while running.
  static const Duration autoUpdateCheckInterval = Duration(hours: 2);

  /// Native MethodChannel name for Android system-wide floating clock overlay.
  static const String floatingOverlayChannel =
      'com.sakina.sakina_adhan/floating_overlay';
}
