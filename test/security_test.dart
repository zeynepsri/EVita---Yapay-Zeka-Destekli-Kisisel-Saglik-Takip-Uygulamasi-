import 'package:flutter_test/flutter_test.dart';

import 'package:evita/services/evita_ai_service.dart';
import 'package:evita/services/input_limits.dart';

void main() {
  group('NumRange', () {
    test('aralık içi değerleri kabul eder', () {
      expect(() => InputLimits.heightCm.check(170), returnsNormally);
      expect(() => InputLimits.stepCount.check(0), returnsNormally);
      expect(() => InputLimits.age.checkOptional(null), returnsNormally);
    });

    test('eksi, sıfır, aşırı büyük ve NaN değerleri reddeder', () {
      expect(() => InputLimits.stepCount.check(-1), throwsA(isA<InvalidInputException>()));
      expect(() => InputLimits.workoutMinutes.check(0), throwsA(isA<InvalidInputException>()));
      expect(() => InputLimits.itemCalories.check(1e9), throwsA(isA<InvalidInputException>()));
      expect(() => InputLimits.weightKg.check(double.nan), throwsA(isA<InvalidInputException>()));
      expect(() => InputLimits.amountMultiplier.check(double.infinity),
          throwsA(isA<InvalidInputException>()));
    });

    test('hata mesajı aralığı belirtir', () {
      try {
        InputLimits.heightCm.check(10);
        fail('hata bekleniyordu');
      } on InvalidInputException catch (e) {
        expect(e.message, 'Boy 50 ile 260 cm arasında olmalı.');
      }
    });
  });

  group('Metin, öğün ve tarih doğrulaması', () {
    test('uzun metni reddeder', () {
      expect(
        () => InputLimits.checkText('a' * 61, 'Ad', InputLimits.nameMaxChars),
        throwsA(isA<InvalidInputException>()),
      );
      expect(
        () => InputLimits.checkText('  ', 'Ad', 10, allowEmpty: false),
        throwsA(isA<InvalidInputException>()),
      );
    });

    test('bilinmeyen öğün türünü ve hatalı tarih kimliğini reddeder', () {
      expect(() => InputLimits.checkMealType('Öğle'), returnsNormally);
      expect(() => InputLimits.checkMealType('Gece'), throwsA(isA<InvalidInputException>()));
      expect(() => InputLimits.checkDateId('2026-12-12'), returnsNormally);
      expect(() => InputLimits.checkDateId('../users/x'), throwsA(isA<InvalidInputException>()));
    });
  });

  group('passwordPolicyProblem', () {
    test('zayıf parolaları reddeder', () {
      expect(passwordPolicyProblem('abc12'), isNotNull);
      expect(passwordPolicyProblem('abcdefgh'), isNotNull);
      expect(passwordPolicyProblem('12345678'), isNotNull);
      expect(passwordPolicyProblem('a1' * 70), isNotNull);
    });

    test('uygun parolayı kabul eder', () {
      expect(passwordPolicyProblem('şifre2026'), isNull);
    });
  });

  group('EvitaAiService.buildPayload', () {
    test('rolleri user/model olarak eşler ve boş mesajları atar', () {
      final payload = EvitaAiService.buildPayload(
        prompt: '  soru  ',
        appContext: 'bağlam',
        history: const [
          EvitaAiTurn(isUser: false, text: 'karşılama'),
          EvitaAiTurn(isUser: true, text: '  '),
          EvitaAiTurn(isUser: true, text: 'önceki'),
        ],
      );
      expect(payload['prompt'], 'soru');
      expect(payload['history'], [
        {'role': 'model', 'text': 'karşılama'},
        {'role': 'user', 'text': 'önceki'},
      ]);
    });

    test('sunucu sınırlarına göre kırpar', () {
      final payload = EvitaAiService.buildPayload(
        prompt: 'a' * 5000,
        appContext: 'b' * 9000,
        history: List.generate(
          30,
          (i) => EvitaAiTurn(isUser: i.isEven, text: 'c' * 3000),
        ),
      );
      expect((payload['prompt'] as String).length, EvitaAiLimits.promptMaxChars);
      expect((payload['appContext'] as String).length, EvitaAiLimits.contextMaxChars);
      final history = payload['history'] as List;
      expect(history.length, EvitaAiLimits.historyMaxItems);
      expect((history.first['text'] as String).length, EvitaAiLimits.historyItemMaxChars);
    });
  });

  group('EvitaAiService.messageForErrorCode', () {
    test('iç hata ayrıntısını kullanıcıya göstermez', () {
      final message = EvitaAiService.messageForErrorCode(
        'internal',
        'stack trace: secret detail',
      );
      expect(message, isNot(contains('secret')));
    });

    test('kota mesajını sunucudan aynen aktarır', () {
      expect(
        EvitaAiService.messageForErrorCode('resource-exhausted', 'Kota doldu.'),
        'Kota doldu.',
      );
    });
  });
}
