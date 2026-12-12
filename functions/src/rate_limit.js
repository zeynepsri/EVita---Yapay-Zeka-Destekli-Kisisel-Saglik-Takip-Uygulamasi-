'use strict';

// Kullanıcı başına günlük kota ve ardışık istekler arası bekleme süresi.
// Kayıtlar aiUsage/{uid} belgesinde tutulur; Firestore kuralları bu koleksiyonu
// istemciye tamamen kapatır, yalnızca Admin SDK (bu fonksiyon) yazabilir.

const DEFAULT_RATE_LIMIT = Object.freeze({
  dailyLimit: 50,
  minIntervalMs: 3000,
});

/** UTC tarihini YYYY-MM-DD biçiminde döndürür. */
function dayKey(nowMs) {
  return new Date(nowMs).toISOString().slice(0, 10);
}

/**
 * Saf karar fonksiyonu: mevcut kayda göre isteğe izin verilip verilmeyeceğini
 * ve yazılacak yeni kaydı hesaplar.
 * @returns {{ allowed: boolean, reason?: 'daily' | 'interval', next?: object }}
 */
function decide(current, nowMs, limits = DEFAULT_RATE_LIMIT) {
  const today = dayKey(nowMs);
  const sameDay = current && current.day === today;
  const count = sameDay && Number.isInteger(current.count) ? current.count : 0;
  const lastMs = current && Number.isFinite(current.lastRequestMs) ? current.lastRequestMs : 0;

  if (nowMs - lastMs < limits.minIntervalMs) {
    return { allowed: false, reason: 'interval' };
  }
  if (count >= limits.dailyLimit) {
    return { allowed: false, reason: 'daily' };
  }
  return {
    allowed: true,
    next: { day: today, count: count + 1, lastRequestMs: nowMs },
  };
}

/**
 * Kotayı Firestore transaction'ı içinde düşer; eş zamanlı iki istek aynı
 * hakkı iki kez kullanamaz.
 */
async function consumeQuota(db, uid, nowMs, limits = DEFAULT_RATE_LIMIT) {
  const ref = db.collection('aiUsage').doc(uid);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const result = decide(snap.exists ? snap.data() : null, nowMs, limits);
    if (result.allowed) tx.set(ref, result.next);
    return result;
  });
}

module.exports = { DEFAULT_RATE_LIMIT, dayKey, decide, consumeQuota };
