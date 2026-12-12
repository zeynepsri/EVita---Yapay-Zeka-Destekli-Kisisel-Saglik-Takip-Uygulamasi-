'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret, defineString } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

const {
  ChatValidationError,
  parseChatRequest,
  buildGeminiBody,
  extractText,
} = require('./src/chat');
const { consumeQuota } = require('./src/rate_limit');

initializeApp();

// Anahtar Secret Manager'da tutulur, istemciye hiç gönderilmez:
//   firebase functions:secrets:set GEMINI_API_KEY
const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');
const GEMINI_MODEL = defineString('GEMINI_MODEL', { default: 'gemini-2.5-flash' });

const GEMINI_TIMEOUT_MS = 30000;

exports.askEvita = onCall(
  {
    region: 'europe-west1',
    secrets: [GEMINI_API_KEY],
    timeoutSeconds: 45,
    memory: '256MiB',
    // Kötüye kullanımda maliyeti sınırlar.
    maxInstances: 5,
    concurrency: 20,
  },
  async (request) => {
    const auth = request.auth;
    if (!auth) {
      throw new HttpsError('unauthenticated', 'Bu özellik için giriş yapmalısın.');
    }
    if (auth.token.email_verified !== true) {
      throw new HttpsError('permission-denied', 'Önce e-posta adresini doğrulamalısın.');
    }

    let chatRequest;
    try {
      chatRequest = parseChatRequest(request.data);
    } catch (err) {
      if (err instanceof ChatValidationError) {
        throw new HttpsError('invalid-argument', err.message);
      }
      throw err;
    }

    const quota = await consumeQuota(getFirestore(), auth.uid, Date.now());
    if (!quota.allowed) {
      const message = quota.reason === 'daily'
        ? 'Bugünkü EVita AI kullanım hakkın doldu. Yarın tekrar deneyebilirsin.'
        : 'Çok hızlı mesaj gönderiyorsun. Birkaç saniye bekleyip tekrar dene.';
      throw new HttpsError('resource-exhausted', message);
    }

    const model = GEMINI_MODEL.value();
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;

    let response;
    try {
      response = await fetch(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': GEMINI_API_KEY.value(),
        },
        body: JSON.stringify(buildGeminiBody(chatRequest)),
        signal: AbortSignal.timeout(GEMINI_TIMEOUT_MS),
      });
    } catch (err) {
      // İstek ya da kullanıcı verisi loglanmaz; yalnızca hata türü.
      logger.warn('Gemini isteği başarısız', { uid: auth.uid, error: err.name });
      throw new HttpsError('unavailable', 'Yapay zeka servisine şu an ulaşılamıyor. Biraz sonra tekrar dene.');
    }

    if (!response.ok) {
      logger.warn('Gemini hata kodu döndürdü', { uid: auth.uid, status: response.status });
      if (response.status === 429) {
        throw new HttpsError('resource-exhausted', 'Yapay zeka servisi şu an yoğun. Biraz sonra tekrar dene.');
      }
      throw new HttpsError('internal', 'Yapay zeka yanıtı alınamadı. Biraz sonra tekrar dene.');
    }

    let decoded;
    try {
      decoded = await response.json();
    } catch (_) {
      throw new HttpsError('internal', 'Yapay zeka yanıtı okunamadı.');
    }

    const text = extractText(decoded);
    if (!text) {
      return {
        text: 'Bu soruya yanıt üretemedim. Sorunu biraz daha açık ya da farklı şekilde yazar mısın?',
      };
    }
    return { text };
  },
);
