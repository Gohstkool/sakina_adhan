enum AudioCategory {
  adhan,
  prayerTimeDhikr,
  repeatingDhikr,
}

extension AudioCategoryX on AudioCategory {
  String get arabicTitle {
    switch (this) {
      case AudioCategory.adhan:
        return 'أصوات الأذان';
      case AudioCategory.prayerTimeDhikr:
        return 'أذكار وأدعية وقت الصلاة';
      case AudioCategory.repeatingDhikr:
        return 'أذكار وأدعية متكررة';
    }
  }
}

/// Represents an audio clip in the Sakina Audio Library:
/// - Built-in offline tone/chime (`isBuiltIn == true`)
/// - Downloadable MP3 from the catalog (`downloadUrl != null`)
/// - User-imported local MP3/WAV file (`isUserCustom == true`)
class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.titleAr,
    required this.subtitleAr,
    required this.category,
    this.downloadUrl,
    this.localFilePath,
    this.isBuiltIn = false,
    this.isUserCustom = false,
    this.builtInToneKey = 'gentle',
  });

  final String id;
  final String titleAr;
  final String subtitleAr;
  final AudioCategory category;
  final String? downloadUrl;
  final String? localFilePath;
  final bool isBuiltIn;
  final bool isUserCustom;

  /// Offline fallback tone profile ('adhan_chime', 'prayer_dhikr', 'gentle').
  final String builtInToneKey;

  bool get isAvailableOffline =>
      isBuiltIn || (localFilePath != null && localFilePath!.isNotEmpty);

  AudioTrack copyWith({
    String? titleAr,
    String? subtitleAr,
    AudioCategory? category,
    String? downloadUrl,
    String? localFilePath,
    bool? isBuiltIn,
    bool? isUserCustom,
    String? builtInToneKey,
  }) {
    return AudioTrack(
      id: id,
      titleAr: titleAr ?? this.titleAr,
      subtitleAr: subtitleAr ?? this.subtitleAr,
      category: category ?? this.category,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      localFilePath: localFilePath ?? this.localFilePath,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      isUserCustom: isUserCustom ?? this.isUserCustom,
      builtInToneKey: builtInToneKey ?? this.builtInToneKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titleAr': titleAr,
      'subtitleAr': subtitleAr,
      'category': category.name,
      'downloadUrl': downloadUrl,
      'localFilePath': localFilePath,
      'isBuiltIn': isBuiltIn,
      'isUserCustom': isUserCustom,
      'builtInToneKey': builtInToneKey,
    };
  }

  factory AudioTrack.fromJson(Map<String, dynamic> json) {
    return AudioTrack(
      id: (json['id'] ?? '') as String,
      titleAr: (json['titleAr'] ?? '') as String,
      subtitleAr: (json['subtitleAr'] ?? '') as String,
      category: AudioCategory.values
              .where((c) => c.name == json['category'])
              .firstOrNull ??
          AudioCategory.repeatingDhikr,
      downloadUrl: json['downloadUrl'] as String?,
      localFilePath: json['localFilePath'] as String?,
      isBuiltIn: json['isBuiltIn'] == true,
      isUserCustom: json['isUserCustom'] == true,
      builtInToneKey: (json['builtInToneKey'] ?? 'gentle') as String,
    );
  }
}
