import '../models/dhikr_item.dart';

const List<DhikrItem> kAdhkarCatalog = [
  // Morning Adhkar
  DhikrItem(
    id: 'm_1',
    category: DhikrCategory.morning,
    text:
        'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
    targetCount: 1,
    virtue: 'مرة واحدة عند الصباح',
  ),
  DhikrItem(
    id: 'm_2',
    category: DhikrCategory.morning,
    text:
        'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ.',
    targetCount: 1,
  ),
  DhikrItem(
    id: 'm_3',
    category: DhikrCategory.morning,
    text:
        'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالإِسْلاَمِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا.',
    targetCount: 3,
    virtue: 'من قالها ثلاثاً حين يصبح وحين يمسي كان حقاً على الله أن يرضيه',
  ),
  DhikrItem(
    id: 'm_4',
    category: DhikrCategory.morning,
    text:
        'بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
    targetCount: 3,
  ),
  DhikrItem(
    id: 'm_5',
    category: DhikrCategory.morning,
    text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
    targetCount: 100,
    virtue: 'حُطّت خطاياه وإن كانت مثل زبد البحر',
  ),

  // Evening Adhkar
  DhikrItem(
    id: 'e_1',
    category: DhikrCategory.evening,
    text:
        'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
    targetCount: 1,
    virtue: 'مرة واحدة عند المساء',
  ),
  DhikrItem(
    id: 'e_2',
    category: DhikrCategory.evening,
    text:
        'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ.',
    targetCount: 1,
  ),
  DhikrItem(
    id: 'e_3',
    category: DhikrCategory.evening,
    text: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
    targetCount: 3,
  ),
  DhikrItem(
    id: 'e_4',
    category: DhikrCategory.evening,
    text:
        'حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
    targetCount: 7,
    virtue: 'كفاه الله ما أهمّه من أمر الدنيا والآخرة',
  ),

  // Sleep Adhkar
  DhikrItem(
    id: 's_1',
    category: DhikrCategory.sleep,
    text: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.',
    targetCount: 1,
  ),
  DhikrItem(
    id: 's_2',
    category: DhikrCategory.sleep,
    text: 'اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.',
    targetCount: 3,
  ),
  DhikrItem(
    id: 's_3',
    category: DhikrCategory.sleep,
    text: 'سُبْحَانَ اللَّهِ (33)، الْحَمْدُ لِلَّهِ (33)، اللَّهُ أَكْبَرُ (34).',
    targetCount: 3,
    virtue: 'خيرٌ من خادم كما أوصى النبي ﷺ',
  ),

  // After Prayer
  DhikrItem(
    id: 'p_1',
    category: DhikrCategory.afterPrayer,
    text:
        'أَسْتَغْفِرُ اللَّهَ (ثلاثاً)، اللَّهُمَّ أَنْتَ السَّلاَمُ وَمِنْكَ السَّلاَمُ، تَبَارَكْتَ يَا ذَا الْجَلاَلِ وَالإِكْرَامِ.',
    targetCount: 1,
  ),
  DhikrItem(
    id: 'p_2',
    category: DhikrCategory.afterPrayer,
    text: 'سُبْحَانَ اللَّهِ.',
    targetCount: 33,
  ),
  DhikrItem(
    id: 'p_3',
    category: DhikrCategory.afterPrayer,
    text: 'الْحَمْدُ لِلَّهِ.',
    targetCount: 33,
  ),
  DhikrItem(
    id: 'p_4',
    category: DhikrCategory.afterPrayer,
    text: 'اللَّهُ أَكْبَرُ.',
    targetCount: 33,
  ),
];

/// Short gentle reminders shown periodically as non-intrusive notifications.
const List<String> kPeriodicGentleAdhkar = [
  'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه',
  'اللهم صلِّ وسلِّم وبارك على نبينا محمد ﷺ',
  'سبحان الله وبحمده، سبحان الله العظيم',
  'لا حول ولا قوة إلا بالله العلي العظيم',
  'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',
  'اللهم إنك عفوٌ تحب العفو فاعفُ عنّا',
  'يا حي يا قيوم برحمتك أستغيث أصلح لي شأني كله',
];
