'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const { decide, dayKey } = require('../src/rate_limit');

const limits = { dailyLimit: 3, minIntervalMs: 3000 };
const t0 = Date.UTC(2026, 11, 12, 10, 0, 0);

test('ilk isteğe izin verir', () => {
  const r = decide(null, t0, limits);
  assert.equal(r.allowed, true);
  assert.deepEqual(r.next, { day: dayKey(t0), count: 1, lastRequestMs: t0 });
});

test('bekleme süresi dolmadan gelen isteği reddeder', () => {
  const r = decide({ day: dayKey(t0), count: 1, lastRequestMs: t0 }, t0 + 1000, limits);
  assert.deepEqual(r, { allowed: false, reason: 'interval' });
});

test('günlük kota dolunca reddeder', () => {
  const r = decide({ day: dayKey(t0), count: 3, lastRequestMs: t0 }, t0 + 10000, limits);
  assert.deepEqual(r, { allowed: false, reason: 'daily' });
});

test('yeni günde sayaç sıfırlanır', () => {
  const nextDay = t0 + 24 * 60 * 60 * 1000;
  const r = decide({ day: dayKey(t0), count: 3, lastRequestMs: t0 }, nextDay, limits);
  assert.equal(r.allowed, true);
  assert.equal(r.next.count, 1);
});

test('bozuk kayıtla güvenli davranır', () => {
  const r = decide({ day: dayKey(t0), count: 'çok', lastRequestMs: 'dün' }, t0, limits);
  assert.equal(r.allowed, true);
  assert.equal(r.next.count, 1);
});
