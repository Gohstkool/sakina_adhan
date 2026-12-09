import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/app_config.dart';
import '../models/release_info.dart';

enum UpdateCheckStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  notConfigured,
  error,
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    this.release,
    this.platformAsset,
    this.errorMessage,
  });

  final UpdateCheckStatus status;
  final ReleaseInfo? release;
  final ReleaseAsset? platformAsset;
  final String? errorMessage;
}

/// Checks GitHub Releases API to automatically detect and notify all devices
/// whenever a new release tag is pushed to the repository.
class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static String currentPlatformKey() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  Future<UpdateCheckResult> checkLatestRelease({
    required String owner,
    required String repo,
    String currentVersion = AppConfig.currentVersion,
    String? platformKeyOverride,
  }) async {
    final trimmedOwner = owner.trim();
    final trimmedRepo = repo.trim();

    if (trimmedOwner.isEmpty ||
        trimmedRepo.isEmpty ||
        trimmedOwner == 'YOUR_GITHUB_USERNAME') {
      return const UpdateCheckResult(
        status: UpdateCheckStatus.notConfigured,
        errorMessage:
            'قم بضبط اسم مستخدم GitHub واسم المستودع في الإعدادات لتفعيل الفحص التلقائي.',
      );
    }

    final uri = Uri.https(
      'api.github.com',
      '/repos/$trimmedOwner/$trimmedRepo/releases/latest',
    );

    try {
      final response = await _client.get(
        uri,
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'SakinaAdhanApp/${AppConfig.currentVersion}',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 404) {
        return const UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          errorMessage: 'لا توجد إصدارات منشورة بعد في هذا المستودع.',
        );
      }

      if (response.statusCode != 200) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.error,
          errorMessage: 'تعذر التحقق من التحديثات (HTTP ${response.statusCode})',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const UpdateCheckResult(
          status: UpdateCheckStatus.error,
          errorMessage: 'استجابة غير متوقعة من GitHub API.',
        );
      }

      final release = ReleaseInfo.fromGitHubJson(decoded);
      final platform = platformKeyOverride ?? currentPlatformKey();
      final asset = release.assetForPlatform(platform);

      if (ReleaseInfo.isNewerVersion(currentVersion, release.version)) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.updateAvailable,
          release: release,
          platformAsset: asset,
        );
      }

      return UpdateCheckResult(
        status: UpdateCheckStatus.upToDate,
        release: release,
        platformAsset: asset,
      );
    } catch (e) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        errorMessage: 'تعذر الاتصال بخادم التحديثات: $e',
      );
    }
  }

  void dispose() {
    _client.close();
  }
}
