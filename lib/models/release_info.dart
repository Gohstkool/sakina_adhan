/// Represents a published release retrieved from GitHub Releases API.
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  final String name;
  final String downloadUrl;
  final int sizeBytes;

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) {
    return ReleaseAsset(
      name: (json['name'] ?? '') as String,
      downloadUrl: (json['browser_download_url'] ?? '') as String,
      sizeBytes: (json['size'] is num) ? (json['size'] as num).toInt() : 0,
    );
  }

  String get formattedSize {
    if (sizeBytes <= 0) return '';
    final mb = sizeBytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    final kb = sizeBytes / 1024;
    return '${kb.toStringAsFixed(0)} KB';
  }
}

class ReleaseInfo {
  const ReleaseInfo({
    required this.tagName,
    required this.version,
    required this.title,
    required this.notes,
    required this.htmlUrl,
    required this.publishedAt,
    required this.assets,
  });

  final String tagName;
  final String version;
  final String title;
  final String notes;
  final String htmlUrl;
  final DateTime? publishedAt;
  final List<ReleaseAsset> assets;

  factory ReleaseInfo.fromGitHubJson(Map<String, dynamic> json) {
    final tag = (json['tag_name'] ?? '') as String;
    final cleanVersion = normalizeVersion(tag);
    final rawAssets = json['assets'];
    final parsedAssets = <ReleaseAsset>[];
    if (rawAssets is List) {
      for (final item in rawAssets) {
        if (item is Map<String, dynamic>) {
          parsedAssets.add(ReleaseAsset.fromJson(item));
        }
      }
    }

    return ReleaseInfo(
      tagName: tag,
      version: cleanVersion,
      title: ((json['name'] ?? tag) as String).trim(),
      notes: ((json['body'] ?? '') as String).trim(),
      htmlUrl: (json['html_url'] ?? '') as String,
      publishedAt: json['published_at'] is String
          ? DateTime.tryParse(json['published_at'] as String)
          : null,
      assets: parsedAssets,
    );
  }

  /// Strips leading 'v'/'V' and build metadata like '+12'.
  static String normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1);
    }
    final plusIdx = v.indexOf('+');
    if (plusIdx != -1) {
      v = v.substring(0, plusIdx);
    }
    final dashIdx = v.indexOf('-');
    if (dashIdx != -1) {
      v = v.substring(0, dashIdx);
    }
    return v.trim();
  }

  /// Returns true when [candidate] is strictly newer than [current].
  static bool isNewerVersion(String current, String candidate) {
    final curParts = _parseParts(normalizeVersion(current));
    final candParts = _parseParts(normalizeVersion(candidate));
    if (curParts.isEmpty || candParts.isEmpty) return false;
    final maxLen = curParts.length > candParts.length
        ? curParts.length
        : candParts.length;
    for (var i = 0; i < maxLen; i++) {
      final a = i < curParts.length ? curParts[i] : 0;
      final b = i < candParts.length ? candParts[i] : 0;
      if (b != a) return b > a;
    }
    return false;
  }

  static List<int> _parseParts(String version) {
    if (version.isEmpty) return const [];
    final parts = version.split('.');
    final result = <int>[];
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null) return const [];
      result.add(n);
    }
    return result;
  }

  /// Picks the best matching downloadable artifact for the given OS identifier.
  /// [platformKey] is one of: 'android', 'windows', 'macos', 'linux', 'ios'.
  ReleaseAsset? assetForPlatform(String platformKey) {
    final extensions = switch (platformKey) {
      'android' => ['.apk'],
      'windows' => ['.msix', '.exe', 'windows.zip', '.zip'],
      'macos' => ['.dmg', 'macos.zip'],
      'linux' => ['.appimage', '.deb', 'linux.tar.gz', '.tar.gz'],
      'ios' => ['.ipa'],
      _ => const <String>[],
    };

    for (final ext in extensions) {
      for (final asset in assets) {
        if (asset.name.toLowerCase().endsWith(ext)) {
          return asset;
        }
      }
    }
    return null;
  }
}
