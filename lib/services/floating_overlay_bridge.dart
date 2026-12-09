import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/app_config.dart';

/// Bridges Flutter to the native Android SYSTEM_ALERT_WINDOW floating clock
/// service (FloatingClockService.kt). On Desktop & iOS, returns gracefully while
/// the in-app/desktop floating clock overlay handles presentation.
class FloatingOverlayBridge {
  const FloatingOverlayBridge();

  static const MethodChannel _channel = MethodChannel(
    AppConfig.floatingOverlayChannel,
  );

  bool get isNativeAndroidOverlayAvailable => !kIsWeb && Platform.isAndroid;

  Future<bool> hasOverlayPermission() async {
    if (!isNativeAndroidOverlayAvailable) return false;
    try {
      final result = await _channel.invokeMethod<bool>('hasPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestOverlayPermission() async {
    if (!isNativeAndroidOverlayAvailable) return;
    try {
      await _channel.invokeMethod<void>('requestPermission');
    } catch (_) {
      // Ignore on unsupported hosts/tests.
    }
  }

  Future<bool> showOverlay({
    required String prayerName,
    required String countdownText,
    required double opacity,
    required bool urgent,
  }) async {
    if (!isNativeAndroidOverlayAvailable) return false;
    try {
      final started = await _channel.invokeMethod<bool>('showOverlay', {
        'prayerName': prayerName,
        'countdown': countdownText,
        'opacity': opacity,
        'urgent': urgent,
      });
      return started ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> updateOverlay({
    required String prayerName,
    required String countdownText,
    required double opacity,
    required bool urgent,
  }) async {
    if (!isNativeAndroidOverlayAvailable) return;
    try {
      await _channel.invokeMethod<void>('updateOverlay', {
        'prayerName': prayerName,
        'countdown': countdownText,
        'opacity': opacity,
        'urgent': urgent,
      });
    } catch (_) {
      // Ignore silently during background/test execution.
    }
  }

  Future<void> hideOverlay() async {
    if (!isNativeAndroidOverlayAvailable) return;
    try {
      await _channel.invokeMethod<void>('hideOverlay');
    } catch (_) {
      // Ignore silently.
    }
  }
}
