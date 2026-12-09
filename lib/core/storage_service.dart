import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';

/// Lightweight local JSON file storage with zero external plugin dependencies.
class StorageService {
  StorageService({this.customFilePath});

  final String? customFilePath;

  File? _resolveFile() {
    if (kIsWeb) return null;
    if (customFilePath != null) return File(customFilePath!);
    try {
      final home = Platform.environment['HOME'] ??
          Platform.environment['USERPROFILE'] ??
          Directory.systemTemp.path;
      final dir = Directory('$home${Platform.pathSeparator}.sakina_adhan');
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return File('${dir.path}${Platform.pathSeparator}settings.json');
    } catch (_) {
      return null;
    }
  }

  Future<AppSettings> loadSettings(AppSettings fallback) async {
    try {
      final file = _resolveFile();
      if (file == null || !await file.exists()) return fallback;
      final content = await file.readAsString();
      final decoded = jsonDecode(content);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded, fallback: fallback);
      }
    } catch (_) {
      // Fall back safely to defaults on any I/O or JSON error.
    }
    return fallback;
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      final file = _resolveFile();
      if (file == null) return;
      await file.writeAsString(jsonEncode(settings.toJson()));
    } catch (_) {
      // Ignore write failures in restricted/test environments.
    }
  }
}
