class EvitaAiContext {
  const EvitaAiContext({
    required this.dateId,
    required this.totalCalories,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFat,
    required this.waterMl,
    required this.burnedCalories,
    required this.mealNamesByType,
    required this.goals,
    required this.profile,
  });

  final String dateId;
  final int totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final int waterMl;
  final int burnedCalories;
  final Map<String, List<String>> mealNamesByType;
  final Map<String, dynamic> goals;
  final Map<String, dynamic> profile;

  bool get hasNutritionData {
    final hasMeals = mealNamesByType.values.any((items) => items.isNotEmpty);
    return hasMeals || totalCalories > 0 || totalProtein > 0 || totalCarbs > 0 || totalFat > 0;
  }

  String toGeminiContext() {
    final mealText = mealNamesByType.entries
        .map((entry) => '${entry.key}: ${entry.value.isEmpty ? 'girilmedi' : entry.value.join(', ')}')
        .join('\n');

    return '''
Tarih: $dateId
Toplam alınan kalori: $totalCalories kcal
Protein: ${totalProtein.toStringAsFixed(1)} g
Karbonhidrat: ${totalCarbs.toStringAsFixed(1)} g
Yağ: ${totalFat.toStringAsFixed(1)} g
Su: $waterMl ml
Yakılan kalori: $burnedCalories kcal
Öğünler:
$mealText
Hedefler: $goals
Profil: $profile
''';
  }
}

class EvitaLocalAiResult {
  const EvitaLocalAiResult({
    required this.answer,
    this.needsGoalSelection = false,
    this.mealType,
  });

  final String answer;
  final bool needsGoalSelection;
  final String? mealType;
}

class EvitaAiEngine {
  static const List<String> mealTypes = ['Sabah', 'Öğle', 'Akşam', 'Ara Öğün'];

  static String normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .trim();
  }

  static bool asksForNutritionEvaluation(String prompt) {
    final q = normalize(prompt);
    return q.contains('beslenmemi degerlendir') ||
        q.contains('bugun ne yedim') ||
        q.contains('makro') ||
        q.contains('kalori durumum') ||
        q.contains('gunluk ozet');
  }

  static bool asksForLowTempoSport(String prompt) {
    final q = normalize(prompt);
    return (q.contains('dusuk tempolu') || q.contains('hafif')) &&
        (q.contains('spor') || q.contains('egzersiz') || q.contains('aktivite'));
  }


  static bool asksForRecipe(String prompt) {
    final q = normalize(prompt);
    return q.contains('tarif') ||
        q.contains('nasil yapilir') ||
        q.contains('nasil pisirilir') ||
        q.contains('malzeme') ||
        q.contains('yapilis');
  }

  static String? detectMealType(String prompt) {
    final q = normalize(prompt);

    if (q.contains('kahvalti') || q.contains('sabah')) return 'Sabah';
    if (q.contains('ogle')) return 'Öğle';
    if (q.contains('aksam')) return 'Akşam';
    if (q.contains('ara ogun') || q.contains('atistirmalik')) return 'Ara Öğün';

    return null;
  }

  static EvitaLocalAiResult? tryAnswerLocally({
    required String prompt,
    required EvitaAiContext context,
    String? selectedGoal,
  }) {
    if (asksForNutritionEvaluation(prompt)) {
      return EvitaLocalAiResult(answer: evaluateToday(context));
    }

    if (asksForLowTempoSport(prompt)) {
      return const EvitaLocalAiResult(answer: '''
Düşük tempolu spor için güvenli birkaç seçenek:

• 30-45 dk tempolu yürüyüş
• 20-30 dk hafif bisiklet
• 20 dk başlangıç seviyesi pilates
• 15-20 dk esneme + mobilite
• 20-30 dk düşük tempolu yoga

Bugün çok yorgunsan yürüyüş + esneme daha iyi olur. Nabzını aşırı yükseltmeden, konuşabilecek tempoda ilerle.''');
    }

    if (asksForRecipe(prompt)) {
      return null;
    }

    final mealType = detectMealType(prompt);
    if (mealType != null) {
      if (selectedGoal == null || selectedGoal.trim().isEmpty) {
        return EvitaLocalAiResult(
          needsGoalSelection: true,
          mealType: mealType,
          answer: '$mealType için öneri yapabilmem adına hedefini seçer misin?',
        );
      }

      return EvitaLocalAiResult(
        answer: suggestMeal(
          mealType: mealType,
          goal: selectedGoal,
          context: context,
        ),
      );
    }

    return null;
  }

  static String evaluateToday(EvitaAiContext context) {
    if (!context.hasNutritionData) {
      return 'Bugün için henüz beslenme kaydı girmemişsin. Beslenmeni değerlendirebilmem için önce Sabah, Öğle, Akşam veya Ara Öğün kısmına yediklerini eklemelisin.';
    }

    final calorieGoal = _numOrNull(context.goals['dailyCalorieGoal']);
    final proteinGoal = _numOrNull(context.goals['dailyProteinGoal']);
    final fatGoal = _numOrNull(context.goals['dailyFatGoal']);

    final notes = <String>[];

    notes.add('Bugünkü özetin: ${context.totalCalories} kcal, ${context.totalProtein.toStringAsFixed(1)} g protein, ${context.totalCarbs.toStringAsFixed(1)} g karbonhidrat, ${context.totalFat.toStringAsFixed(1)} g yağ.');

    if (calorieGoal != null) {
      final diff = context.totalCalories - calorieGoal;
      if (diff.abs() <= 150) {
        notes.add('Kalori hedefinin oldukça yakınındasın.');
      } else if (diff > 150) {
        notes.add('Kalori hedefini yaklaşık ${diff.round()} kcal geçmişsin; sonraki öğünde daha hafif, sebze/protein ağırlıklı seçim iyi olur.');
      } else {
        notes.add('Kalori hedefinin yaklaşık ${diff.abs().round()} kcal altındasın; sonraki öğünde dengeli bir protein + kompleks karbonhidrat ekleyebilirsin.');
      }
    }

    if (proteinGoal != null) {
      if (context.totalProtein < proteinGoal * 0.65) {
        notes.add('Protein alımın hedefe göre düşük görünüyor. Yoğurt, yumurta, tavuk, balık, peynir veya baklagil eklemek mantıklı olur.');
      } else {
        notes.add('Protein alımın fena değil; günün kalanında dengeyi korumaya çalış.');
      }
    } else if (context.totalProtein < 40) {
      notes.add('Protein miktarın düşük görünüyor. Bir sonraki öğünde protein kaynağı eklemelisin.');
    }

    if (fatGoal != null && context.totalFat > fatGoal * 1.15) {
      notes.add('Yağ alımın hedefin üstüne çıkmış olabilir; kızartma, fazla yağlı sos ve kuruyemiş porsiyonlarına dikkat et.');
    }

    if (context.waterMl < 1200) {
      notes.add('Su tüketimin düşük görünüyor. Gün içinde su eklemeyi unutma.');
    }

    return notes.join('\n\n');
  }

  static String suggestMeal({
    required String mealType,
    required String goal,
    required EvitaAiContext context,
  }) {
    final normalizedGoal = normalize(goal);
    final alreadyAte = context.mealNamesByType[mealType] ?? const [];
    final alreadyText = alreadyAte.isEmpty
        ? 'Bu öğün için henüz kayıt yok.'
        : 'Bu öğünde zaten şunlar var: ${alreadyAte.join(', ')}.';

    final suggestions = _mealAlternatives(mealType, normalizedGoal);

    return '''
Hedefin: $goal
$alreadyText

$mealType için uygun alternatifler:

${suggestions.map((item) => '• $item').join('\n')}

Küçük not: Gün içinde protein düşükse yoğurt, yumurta, tavuk, balık veya baklagil ekle; yağ yüksekse kızartma/sos/kuruyemiş porsiyonunu azalt.''';
  }

  static List<String> _mealAlternatives(String mealType, String goal) {
    final loseWeight = goal.contains('ver');
    final gainWeight = goal.contains('al');

    if (mealType == 'Sabah') {
      if (loseWeight) {
        return [
          '2 yumurta + bol yeşillik + 1 dilim tam buğday ekmeği',
          'Yoğurt/kefir + yulaf + tarçın + az meyve',
          'Lor peynirli sebzeli omlet + domates/salatalık',
        ];
      }
      if (gainWeight) {
        return [
          'Yumurta + peynir + tam buğday ekmeği + zeytin + 1 bardak süt',
          'Yulaf + süt + muz + fıstık ezmesi',
          'Peynirli tost + ayran + meyve',
        ];
      }
      return [
        'Yumurta + peynir + yeşillik + 1-2 dilim tam tahıllı ekmek',
        'Yoğurt + yulaf + meyve',
        'Sebzeli omlet + ayran/kefir',
      ];
    }

    if (mealType == 'Öğle') {
      if (loseWeight) {
        return [
          'Izgara tavuklu büyük salata + ayran',
          'Mercimek çorbası + yoğurt + salata',
          'Ton balıklı salata + 1 ince dilim tam buğday ekmeği',
        ];
      }
      if (gainWeight) {
        return [
          'Tavuk/pilav + yoğurt + salata',
          'Köfte + bulgur pilavı + ayran',
          'Nohut/kurufasulye + pilav + cacık',
        ];
      }
      return [
        'Protein kaynağı + bulgur/patates gibi kompleks karbonhidrat + salata',
        'Baklagil yemeği + yoğurt + salata',
        'Tavuklu/sebzeli dürüm + ayran',
      ];
    }

    if (mealType == 'Akşam') {
      if (loseWeight) {
        return [
          'Izgara balık/tavuk + bol salata + yoğurt',
          'Zeytinyağlı sebze yemeği + yoğurt',
          'Sebzeli omlet + salata',
        ];
      }
      if (gainWeight) {
        return [
          'Et/tavuk + makarna veya bulgur + yoğurt',
          'Fırın patates + tavuk + salata',
          'Baklagil yemeği + pilav + cacık',
        ];
      }
      return [
        'Sebze + protein + yoğurt dengesi',
        'Balık/tavuk + salata + küçük porsiyon bulgur',
        'Baklagil + yoğurt + salata',
      ];
    }

    if (loseWeight) {
      return [
        'Yoğurt + tarçın',
        '1 porsiyon meyve + 8-10 badem',
        'Kefir veya ayran',
      ];
    }
    if (gainWeight) {
      return [
        'Süt + muz + yulaf',
        'Tam buğday tost + ayran',
        'Yoğurt + granola + meyve',
      ];
    }
    return [
      'Meyve + yoğurt',
      'Kefir + birkaç ceviz',
      'Ayran + küçük tost',
    ];
  }

  static num? _numOrNull(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    if (value is String) return num.tryParse(value.replaceAll(',', '.'));
    return null;
  }
}
