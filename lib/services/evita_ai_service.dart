import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// Sunucu tarafındaki `askEvita` Cloud Function'ı ile aynı sınırlar.
/// İstemcide erken uyarı içindir; asıl doğrulama sunucuda yapılır.
class EvitaAiLimits {
  EvitaAiLimits._();

  static const int promptMaxChars = 1000;
  static const int contextMaxChars = 4000;
  static const int historyMaxItems = 10;
  static const int historyItemMaxChars = 2000;
}

/// Sohbet geçmişindeki tek bir mesaj.
class EvitaAiTurn {
  const EvitaAiTurn({required this.isUser, required this.text});

  final bool isUser;
  final String text;
}

/// Yapay zeka sorularını Firebase Cloud Functions üzerinden gönderir.
///
/// Gemini API anahtarı uygulamada YOKTUR; yalnızca sunucuda (Secret Manager)
/// durur. Fonksiyon girişte oturum, e-posta doğrulaması ve kullanıcı başına
/// kota kontrolü yapar.
class EvitaAiService {
  EvitaAiService({FirebaseFunctions? functions})
      : _functions =
            functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFunctions _functions;

  Future<String> ask({
    required String prompt,
    required String appContext,
    List<EvitaAiTurn> history = const [],
  }) async {
    final callable = _functions.httpsCallable(
      'askEvita',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 50)),
    );

    try {
      final result = await callable.call<Map<String, dynamic>>(
        buildPayload(prompt: prompt, appContext: appContext, history: history),
      );
      final text = result.data['text'];
      if (text is String && text.trim().isNotEmpty) return text.trim();
      return 'EVita AI yanıt üretemedi. Sorunu biraz daha açık yazar mısın?';
    } on FirebaseFunctionsException catch (e) {
      if (kDebugMode) debugPrint('askEvita hata kodu: ${e.code}');
      return messageForErrorCode(e.code, e.message);
    } on TimeoutException {
      return 'EVita AI isteği zaman aşımına uğradı. İnternet bağlantını kontrol edip tekrar dene.';
    }
  }

  /// Sunucuya gönderilecek veriyi kurar ve sınırlara göre kırpar.
  @visibleForTesting
  static Map<String, dynamic> buildPayload({
    required String prompt,
    required String appContext,
    required List<EvitaAiTurn> history,
  }) {
    final recent = history
        .where((turn) => turn.text.trim().isNotEmpty)
        .toList()
        .reversed
        .take(EvitaAiLimits.historyMaxItems)
        .toList()
        .reversed;

    return {
      'prompt': _truncate(prompt.trim(), EvitaAiLimits.promptMaxChars),
      'appContext': _truncate(appContext.trim(), EvitaAiLimits.contextMaxChars),
      'history': [
        for (final turn in recent)
          {
            'role': turn.isUser ? 'user' : 'model',
            'text': _truncate(turn.text.trim(), EvitaAiLimits.historyItemMaxChars),
          },
      ],
    };
  }

  /// Sunucu hata kodunu kullanıcıya gösterilecek mesaja çevirir. Ham hata
  /// ayrıntısı gösterilmez; yalnızca sunucunun kendi yazdığı kullanıcı mesajları
  /// (invalid-argument, resource-exhausted) aynen aktarılır.
  @visibleForTesting
  static String messageForErrorCode(String code, String? serverMessage) {
    switch (code) {
      case 'unauthenticated':
        return 'Bu özellik için giriş yapmalısın.';
      case 'permission-denied':
        return 'Bu özelliği kullanmak için e-posta adresini doğrulamalısın.';
      case 'invalid-argument':
      case 'resource-exhausted':
        return serverMessage ?? 'İstek şu an işlenemedi. Biraz sonra tekrar dene.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'EVita AI şu an ulaşılamıyor. İnternet bağlantını kontrol edip tekrar dene.';
      default:
        return 'EVita AI yanıtı alınamadı. Biraz sonra tekrar dene.';
    }
  }

  static String _truncate(String value, int maxChars) {
    if (value.length <= maxChars) return value;
    return value.substring(0, maxChars);
  }
}
