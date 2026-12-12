import 'package:flutter_test/flutter_test.dart';

import 'package:evita/services/evita_ai_engine.dart';

EvitaAiContext _context({
  int calories = 0,
  double protein = 0,
  int waterMl = 0,
  Map<String, List<String>>? meals,
  Map<String, dynamic>? goals,
}) {
  return EvitaAiContext(
    dateId: '2026-12-11',
    totalCalories: calories,
    totalProtein: protein,
    totalCarbs: 0,
    totalFat: 0,
    waterMl: waterMl,
    burnedCalories: 0,
    mealNamesByType: meals ??
        {for (final type in EvitaAiEngine.mealTypes) type: <String>[]},
    goals: goals ?? <String, dynamic>{},
    profile: <String, dynamic>{},
  );
}

void main() {
  group('EvitaAiEngine.normalize', () {
    test('Türkçe karakterleri sadeleştirir', () {
      expect(EvitaAiEngine.normalize('  Öğle Kahvaltısı Ş '), 'ogle kahvaltisi s');
    });
  });

  group('EvitaAiEngine.detectMealType', () {
    test('öğünleri tanır', () {
      expect(EvitaAiEngine.detectMealType('Kahvaltıda ne yesem?'), 'Sabah');
      expect(EvitaAiEngine.detectMealType('öğle için öneri'), 'Öğle');
      expect(EvitaAiEngine.detectMealType('akşam yemeği'), 'Akşam');
      expect(EvitaAiEngine.detectMealType('atıştırmalık öner'), 'Ara Öğün');
      expect(EvitaAiEngine.detectMealType('merhaba'), isNull);
    });
  });

  group('EvitaAiEngine.tryAnswerLocally', () {
    test('tarif sorularını Gemini\'ye bırakır', () {
      final result = EvitaAiEngine.tryAnswerLocally(
        prompt: 'Akşam için mercimek çorbası tarifi',
        context: _context(),
      );
      expect(result, isNull);
    });

    test('öğün sorusunda hedef seçimi ister', () {
      final result = EvitaAiEngine.tryAnswerLocally(
        prompt: 'Öğle için ne yesem?',
        context: _context(),
      );
      expect(result, isNotNull);
      expect(result!.needsGoalSelection, isTrue);
      expect(result.mealType, 'Öğle');
    });

    test('hedef seçilince öneri verir', () {
      final result = EvitaAiEngine.tryAnswerLocally(
        prompt: 'Öğle için ne yesem?',
        context: _context(),
        selectedGoal: 'Kilo vermek',
      );
      expect(result!.needsGoalSelection, isFalse);
      expect(result.answer, contains('Izgara tavuklu büyük salata'));
    });
  });

  group('EvitaAiEngine.evaluateToday', () {
    test('kayıt yoksa uyarır', () {
      expect(
        EvitaAiEngine.evaluateToday(_context()),
        contains('henüz beslenme kaydı girmemişsin'),
      );
    });

    test('hedefi aşan kaloriyi ve düşük suyu bildirir', () {
      final text = EvitaAiEngine.evaluateToday(
        _context(
          calories: 2500,
          protein: 100,
          waterMl: 500,
          goals: {'dailyCalorieGoal': 2000},
        ),
      );
      expect(text, contains('yaklaşık 500 kcal geçmişsin'));
      expect(text, contains('Su tüketimin düşük'));
    });
  });
}
