'use strict';

// firestore.rules testleri. Emülatörle çalıştırın:
//   cd firestore-tests
//   npm install
//   npm test        (Java 21+ gerekir; JAVA_HOME ayarlı olmalı)

const { readFileSync } = require('node:fs');
const path = require('node:path');
const { before, after, beforeEach, describe, test } = require('node:test');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  addDoc,
  collection,
  serverTimestamp,
} = require('firebase/firestore');

const ALICE = 'alice';
const BOB = 'bob';
const DAY = '2026-12-12';

let env;

function db(uid, { verified = true, email = `${uid}@example.com` } = {}) {
  return env.authenticatedContext(uid, { email, email_verified: verified }).firestore();
}

function userDocData(uid, overrides = {}) {
  return {
    email: `${uid}@example.com`,
    role: 'member',
    createdAt: serverTimestamp(),
    profile: { name: 'Ali', heightCm: null, weightKg: null, age: null, gender: '' },
    goals: {
      dailyStepGoal: null,
      dailyWaterGoalMl: null,
      dailyCalorieGoal: null,
      dailyProteinGoal: null,
      dailyCarbGoal: null,
      dailyFatGoal: null,
    },
    ...overrides,
  };
}

function dailyData(overrides = {}) {
  return {
    date: DAY,
    totalCalories: 0,
    totalProtein: 0,
    totalCarbs: 0,
    totalFat: 0,
    stepCount: null,
    burnedCalories: 0,
    waterMl: 0,
    manualWaterMl: 0,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

function mealItem(overrides = {}) {
  return {
    foodId: 'f001',
    foodName: 'Un',
    unitName: '1 x yemek kaşığı',
    grams: 15,
    amountUnit: 'g',
    itemType: 'raw_food',
    hydrationMl: 0,
    calories: 55,
    protein: 1.5,
    carbs: 11.4,
    fat: 0.1,
    amountLabel: '15.0 g',
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

function workout(overrides = {}) {
  return {
    workoutName: 'Yürüyüş',
    durationMinutes: 30,
    burnedCalories: 100,
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

const dailyPath = (uid) => `users/${uid}/dailyRecords/${DAY}`;
const itemsPath = (uid, meal = 'Sabah') => `${dailyPath(uid)}/meals/${meal}/items`;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-evita',
    firestore: {
      rules: readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  // Mevcut kullanıcı belgeleri ve günlük kayıtlar (kurallar atlanarak).
  await env.withSecurityRulesDisabled(async (ctx) => {
    const admin = ctx.firestore();
    for (const uid of [ALICE, BOB]) {
      await setDoc(doc(admin, `users/${uid}`), userDocData(uid, { createdAt: new Date() }));
      await setDoc(doc(admin, dailyPath(uid)), dailyData({ createdAt: new Date(), updatedAt: new Date() }));
    }
  });
});

describe('Madde 2: başka kullanıcının verisi', () => {
  test('kullanıcı kendi belgesini okuyabilir', async () => {
    await assertSucceeds(getDoc(doc(db(ALICE), `users/${ALICE}`)));
  });

  test('başka kullanıcının belgesi ve günlük kaydı okunamaz/yazılamaz', async () => {
    const alice = db(ALICE);
    await assertFails(getDoc(doc(alice, `users/${BOB}`)));
    await assertFails(getDoc(doc(alice, dailyPath(BOB))));
    await assertFails(addDoc(collection(alice, itemsPath(BOB)), mealItem()));
    await assertFails(setDoc(doc(alice, dailyPath(BOB)), dailyData()));
  });

  test('oturumsuz erişim reddedilir', async () => {
    const anon = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(anon, `users/${ALICE}`)));
  });
});

describe('Madde 8: rol yükseltme', () => {
  test('kayıtta role: admin reddedilir, member kabul edilir', async () => {
    await env.clearFirestore();
    const carol = db('carol', { verified: false });
    await assertFails(setDoc(doc(carol, 'users/carol'), userDocData('carol', { role: 'admin' })));
    await assertSucceeds(setDoc(doc(carol, 'users/carol'), userDocData('carol')));
  });

  test('profil güncellemesine role: admin eklenemez', async () => {
    const alice = db(ALICE);
    await assertFails(updateDoc(doc(alice, `users/${ALICE}`), { role: 'admin' }));
    await assertFails(setDoc(doc(alice, `users/${ALICE}`), { role: 'admin' }, { merge: true }));
  });

  test('email ve createdAt değiştirilemez, bilinmeyen alan eklenemez', async () => {
    const alice = db(ALICE);
    await assertFails(updateDoc(doc(alice, `users/${ALICE}`), { email: 'x@example.com' }));
    await assertFails(updateDoc(doc(alice, `users/${ALICE}`), { isAdmin: true }));
  });

  test('profil ve hedef güncellemesi geçerli aralıkta kabul edilir', async () => {
    const alice = db(ALICE);
    await assertSucceeds(setDoc(
      doc(alice, `users/${ALICE}`),
      { profile: { name: 'Ayşe', heightCm: 170, weightKg: 62.5, age: 30 }, goals: { dailyStepGoal: 8000 } },
      { merge: true },
    ));
  });

  test('başkasının e-postasıyla kullanıcı belgesi oluşturulamaz', async () => {
    await env.clearFirestore();
    const carol = db('carol');
    await assertFails(setDoc(doc(carol, 'users/carol'), userDocData('carol', { email: 'baska@example.com' })));
  });
});

describe('Madde 5/14: sayı ve alan doğrulaması', () => {
  test('geçersiz profil ve hedef değerleri reddedilir', async () => {
    const alice = db(ALICE);
    const ref = doc(alice, `users/${ALICE}`);
    for (const profile of [{ heightCm: -5 }, { weightKg: 0 }, { age: 9999 }, { name: 'a'.repeat(61) }, { heightCm: '170' }]) {
      await assertFails(setDoc(ref, { profile }, { merge: true }));
    }
    for (const goals of [{ dailyStepGoal: 0 }, { dailyCalorieGoal: -100 }, { dailyFatGoal: 1e9 }]) {
      await assertFails(setDoc(ref, { goals }, { merge: true }));
    }
  });

  test('günlük kayıtta eksi/aşırı değer ve bilinmeyen alan reddedilir', async () => {
    const ref = doc(db(ALICE), dailyPath(ALICE));
    await assertFails(setDoc(ref, { stepCount: -1 }, { merge: true }));
    await assertFails(setDoc(ref, { stepCount: 1e9 }, { merge: true }));
    await assertFails(setDoc(ref, { manualWaterMl: -250 }, { merge: true }));
    await assertFails(setDoc(ref, { totalCalories: -10 }, { merge: true }));
    await assertFails(setDoc(ref, { hacked: true }, { merge: true }));
    await assertSucceeds(setDoc(ref, { stepCount: 5200, updatedAt: serverTimestamp() }, { merge: true }));
  });

  test('geçersiz tarih kimliği ve uyuşmayan date alanı reddedilir', async () => {
    const alice = db(ALICE);
    await assertFails(setDoc(doc(alice, `users/${ALICE}/dailyRecords/bugun`), dailyData({ date: 'bugun' })));
    await assertFails(setDoc(doc(alice, `users/${ALICE}/dailyRecords/2026-12-13`), dailyData()));
  });

  test('öğün kalemi: geçerli kabul, eksi/sıfır/aşırı değer reddedilir', async () => {
    const items = collection(db(ALICE), itemsPath(ALICE));
    await assertSucceeds(addDoc(items, mealItem()));
    await assertFails(addDoc(items, mealItem({ calories: -500 })));
    await assertFails(addDoc(items, mealItem({ grams: 0 })));
    await assertFails(addDoc(items, mealItem({ protein: 1e6 })));
    await assertFails(addDoc(items, mealItem({ foodName: '' })));
    await assertFails(addDoc(items, mealItem({ extra: 'x' })));
    await assertFails(addDoc(items, mealItem({ createdAt: new Date(2000, 0, 1) })));
  });

  test('geçersiz öğün türü reddedilir', async () => {
    await assertFails(addDoc(collection(db(ALICE), itemsPath(ALICE, 'Gece')), mealItem()));
  });

  test('öğün kalemi sonradan değiştirilemez', async () => {
    const alice = db(ALICE);
    const ref = await addDoc(collection(alice, itemsPath(ALICE)), mealItem());
    await assertFails(updateDoc(ref, { calories: 1 }));
  });

  test('antrenman: süre 0, eksi kalori ve aşırı değer reddedilir', async () => {
    const workouts = collection(db(ALICE), `${dailyPath(ALICE)}/workouts`);
    await assertSucceeds(addDoc(workouts, workout()));
    await assertFails(addDoc(workouts, workout({ durationMinutes: 0 })));
    await assertFails(addDoc(workouts, workout({ burnedCalories: -1 })));
    await assertFails(addDoc(workouts, workout({ durationMinutes: 100000 })));
  });
});

describe('E-posta doğrulaması ve kapalı koleksiyonlar', () => {
  test('doğrulanmamış kullanıcı günlük veriye erişemez', async () => {
    const unverified = db(ALICE, { verified: false });
    await assertFails(getDoc(doc(unverified, dailyPath(ALICE))));
    await assertFails(addDoc(collection(unverified, itemsPath(ALICE)), mealItem()));
  });

  test('aiUsage istemciye kapalıdır (kota sıfırlanamaz)', async () => {
    const alice = db(ALICE);
    await assertFails(getDoc(doc(alice, `aiUsage/${ALICE}`)));
    await assertFails(setDoc(doc(alice, `aiUsage/${ALICE}`), { count: 0 }));
  });

  test('tanımsız koleksiyonlar kapalıdır', async () => {
    await assertFails(setDoc(doc(db(ALICE), 'admin/settings'), { x: 1 }));
  });
});
