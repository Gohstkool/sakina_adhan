enum DhikrCategory {
  morning,
  evening,
  sleep,
  afterPrayer,
}

extension DhikrCategoryX on DhikrCategory {
  String get arabicTitle {
    switch (this) {
      case DhikrCategory.morning:
        return 'أذكار الصباح';
      case DhikrCategory.evening:
        return 'أذكار المساء';
      case DhikrCategory.sleep:
        return 'أذكار النوم';
      case DhikrCategory.afterPrayer:
        return 'بعد الصلاة';
    }
  }
}

class DhikrItem {
  const DhikrItem({
    required this.id,
    required this.category,
    required this.text,
    required this.targetCount,
    this.virtue,
  });

  final String id;
  final DhikrCategory category;
  final String text;
  final int targetCount;
  final String? virtue;
}
