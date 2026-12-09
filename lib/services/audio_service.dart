import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/audio_track.dart';

/// Cross-platform audio playback, MP3 download manager, and device audio importer.
/// - On Android: invokes native `MediaPlayer` + offline WAV chime synthesizer +
///   `ACTION_OPEN_DOCUMENT` file picker via MethodChannel `com.sakina.sakina_adhan/audio`.
/// - On Desktop: downloads MP3s locally to `~/.sakina_adhan/audio/` and plays via
///   OS-native audio players (macOS `afplay`, Linux `paplay`/`aplay`/`ffplay`, Windows PowerShell/MediaPlayer).
class AudioService {
  AudioService({http.Client? client}) : _client = client ?? http.Client();

  static const MethodChannel _channel = MethodChannel(
    'com.sakina.sakina_adhan/audio',
  );

  final http.Client _client;
  Process? _desktopProcess;

  Directory? _audioDir() {
    if (kIsWeb) return null;
    try {
      final home = Platform.environment['HOME'] ??
          Platform.environment['USERPROFILE'] ??
          Directory.systemTemp.path;
      final dir = Directory(
        '$home${Platform.pathSeparator}.sakina_adhan${Platform.pathSeparator}audio',
      );
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Checks if a downloadable track already exists locally on disk.
  String? existingLocalPath(String trackId) {
    final dir = _audioDir();
    if (dir == null) return null;
    for (final ext in const ['mp3', 'wav', 'm4a', 'ogg']) {
      final file = File('${dir.path}${Platform.pathSeparator}$trackId.$ext');
      if (file.existsSync() && file.lengthSync() > 100) {
        return file.path;
      }
    }
    return null;
  }

  /// Downloads an audio track from its remote URL into local offline storage.
  Future<String?> downloadTrack(AudioTrack track) async {
    final url = track.downloadUrl;
    if (url == null || url.isEmpty) return null;

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final savedPath = await _channel.invokeMethod<String>('downloadAudio', {
          'id': track.id,
          'url': url,
        });
        if (savedPath != null && savedPath.isNotEmpty) return savedPath;
      } catch (_) {
        // Fall through to Dart HTTP fallback if native helper unavailable.
      }
    }

    final dir = _audioDir();
    if (dir == null) return null;

    try {
      final resp = await _client
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 25));
      if (resp.statusCode != 200 || resp.bodyBytes.length < 512) return null;
      final outFile = File('${dir.path}${Platform.pathSeparator}${track.id}.mp3');
      await outFile.writeAsBytes(resp.bodyBytes, flush: true);
      return outFile.path;
    } catch (_) {
      return null;
    }
  }

  /// Opens the native Android file picker to import a user MP3/WAV into app storage.
  Future<({String name, String path})?> pickCustomAudioFile() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final map = await _channel.invokeMapMethod<String, dynamic>(
          'pickAudioFile',
        );
        if (map != null && map['path'] is String) {
          return (
            name: (map['name'] as String?) ?? 'ملف صوتي مخصص',
            path: map['path'] as String,
          );
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Plays a track (using local MP3/WAV if downloaded/imported, otherwise offline synthesized chime).
  Future<void> playTrack(AudioTrack track, {double volume = 1.0}) async {
    await stop();
    if (kIsWeb) return;

    final filePath = track.localFilePath ?? existingLocalPath(track.id);

    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('play', {
          'filePath': filePath,
          'toneKey': track.builtInToneKey,
          'volume': volume.clamp(0.05, 1.0),
        });
      } catch (_) {
        // Ignore gracefully in unit/widget tests.
      }
      return;
    }

    if (filePath != null && File(filePath).existsSync()) {
      await _playDesktopFile(filePath);
    }
  }

  Future<void> _playDesktopFile(String filePath) async {
    try {
      if (Platform.isMacOS) {
        _desktopProcess = await Process.start('afplay', [filePath]);
      } else if (Platform.isLinux) {
        _desktopProcess = await Process.start('ffplay', [
          '-nodisp',
          '-autoexit',
          filePath,
        ]);
      } else if (Platform.isWindows) {
        final escaped = filePath.replaceAll("'", "''");
        _desktopProcess = await Process.start('powershell', [
          '-NoProfile',
          '-Command',
          "Add-Type -AssemblyName presentationCore; "
              "\$p = New-Object System.Windows.Media.MediaPlayer; "
              "\$p.Open([uri]'$escaped'); \$p.Play(); Start-Sleep -Seconds 30",
        ]);
      }
    } catch (_) {
      // Ignore if external audio binary is missing in headless/test hosts.
    }
  }

  Future<void> stop() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('stop');
      } catch (_) {}
    }
    _desktopProcess?.kill();
    _desktopProcess = null;
  }

  void dispose() {
    _desktopProcess?.kill();
    _client.close();
  }
}
