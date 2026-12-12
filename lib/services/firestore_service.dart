import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'input_limits.dart';

/// Yazma yöntemleri girdileri [InputLimits] ile doğrular ve aralık dışı
/// değerlerde [InvalidInputException] fırlatır. Aynı sınırlar Firestore
/// kurallarında da uygulanır; istemci kontrolü atlatılsa bile sunucu reddeder.
class FirestoreService {
  FirestoreService._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? get uid => _auth.currentUser?.uid;

  static String get todayId {
    final now = DateTime.now();

    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  static DocumentReference<Map<String, dynamic>> userDoc() {
    final currentUid = uid;

    if (currentUid == null) {
      throw Exception('Kullanıcı oturum açmamış.');
    }

    return _db.collection('users').doc(currentUid);
  }

  static DocumentReference<Map<String, dynamic>> dailyRecordDoc([
    String? dateId,
  ]) {
    final id = dateId ?? todayId;
    InputLimits.checkDateId(id);
    return userDoc().collection('dailyRecords').doc(id);
  }

  static Future<void> createUserDocumentIfNotExists(
    User user, {
    String? name,
  }) async {
    final ref = _db.collection('users').doc(user.uid);
    final snapshot = await ref.get();

    if (snapshot.exists) return;

    var displayName = (name ?? user.displayName ?? '').trim();
    if (displayName.length > InputLimits.nameMaxChars) {
      displayName = displayName.substring(0, InputLimits.nameMaxChars);
    }

    await ref.set({
      'email': user.email,
      'role': 'member',
      'createdAt': FieldValue.serverTimestamp(),
      'profile': {
        'name': displayName,
        'heightCm': null,
        'weightKg': null,
        'age': null,
        'gender': '',
      },
      'goals': {
        'dailyStepGoal': null,
        'dailyWaterGoalMl': null,
        'dailyCalorieGoal': null,
        'dailyProteinGoal': null,
        'dailyCarbGoal': null,
        'dailyFatGoal': null,
      },
    });
  }

  static Future<void> createDailyRecordIfNotExists([String? dateId]) async {
    final ref = dailyRecordDoc(dateId);
    final snapshot = await ref.get();

    if (snapshot.exists) return;

    await ref.set({
      'date': dateId ?? todayId,
      'totalCalories': 0,
      'totalProtein': 0.0,
      'totalCarbs': 0.0,
      'totalFat': 0.0,
      'stepCount': null,
      'burnedCalories': 0,
      'waterMl': 0,
      'manualWaterMl': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> watchUser() {
    return userDoc().snapshots();
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> watchDailyRecord([
    String? dateId,
  ]) {
    return dailyRecordDoc(dateId).snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> watchMealItems({
    required String mealType,
    String? dateId,
  }) {
    return dailyRecordDoc(dateId)
        .collection('meals')
        .doc(mealType)
        .collection('items')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  static Future<void> updateGoals({
    int? dailyStepGoal,
    int? dailyWaterGoalMl,
    int? dailyCalorieGoal,
    double? dailyProteinGoal,
    double? dailyCarbGoal,
    double? dailyFatGoal,
  }) async {
    InputLimits.stepGoal.checkOptional(dailyStepGoal);
    InputLimits.waterGoalMl.checkOptional(dailyWaterGoalMl);
    InputLimits.calorieGoal.checkOptional(dailyCalorieGoal);
    InputLimits.macroGoal.checkOptional(dailyProteinGoal);
    InputLimits.macroGoal.checkOptional(dailyCarbGoal);
    InputLimits.macroGoal.checkOptional(dailyFatGoal);

    await userDoc().set({
      'goals': {
        'dailyStepGoal': ?dailyStepGoal,
        'dailyWaterGoalMl': ?dailyWaterGoalMl,
        'dailyCalorieGoal': ?dailyCalorieGoal,
        'dailyProteinGoal': ?dailyProteinGoal,
        'dailyCarbGoal': ?dailyCarbGoal,
        'dailyFatGoal': ?dailyFatGoal,
      }
    }, SetOptions(merge: true));
  }

  static Future<void> updateProfile({
    String? name,
    int? heightCm,
    double? weightKg,
    int? age,
    String? gender,
  }) async {
    if (name != null) {
      InputLimits.checkText(name, 'Ad Soyad', InputLimits.nameMaxChars);
    }
    if (gender != null) {
      InputLimits.checkText(gender, 'Cinsiyet', InputLimits.genderMaxChars);
    }
    InputLimits.heightCm.checkOptional(heightCm);
    InputLimits.weightKg.checkOptional(weightKg);
    InputLimits.age.checkOptional(age);

    await userDoc().set({
      'profile': {
        'name': ?name,
        'heightCm': ?heightCm,
        'weightKg': ?weightKg,
        'age': ?age,
        'gender': ?gender,
      }
    }, SetOptions(merge: true));
  }

  static Future<void> updateDailySteps({
    required int stepCount,
    String? dateId,
  }) async {
    InputLimits.stepCount.check(stepCount);
    await createDailyRecordIfNotExists(dateId);

    await dailyRecordDoc(dateId).set({
      'stepCount': stepCount,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Elle girilen suyu [deltaMl] kadar artırır/azaltır (ör. +250 / -250).
  ///
  /// Sadece `manualWaterMl` değişir; toplam `waterMl` her zaman
  /// içeceklerden gelen sıvı + elle girilen su olarak yeniden hesaplanır.
  /// Böylece içecekler iki kez sayılmaz.
  static Future<void> addWater({
    required int deltaMl,
    String? dateId,
  }) async {
    InputLimits.waterDeltaMl.check(deltaMl);
    await createDailyRecordIfNotExists(dateId);
    final ref = dailyRecordDoc(dateId);

    await _runSerialized(ref.path, () async {
      final snapshot = await ref.get();
      final data = snapshot.data() ?? <String, dynamic>{};
      final currentManual = ((data['manualWaterMl'] ?? 0) as num).toInt();
      final newManual = (currentManual + deltaMl)
          .clamp(
            InputLimits.manualWaterMl.min.toInt(),
            InputLimits.manualWaterMl.max.toInt(),
          )
          .toInt();

      await ref.set({
        'manualWaterMl': newManual,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _recalculateDailyNutritionUnlocked(dateId);
    });
  }

  // Aynı gün için toplam hesaplamalarını sırayla çalıştırır; hızlı arka arkaya
  // eklemelerde iki hesaplamanın birbirinin sonucunu ezmesini engeller.
  static final Map<String, Future<void>> _locks = {};

  static Future<void> _runSerialized(
    String key,
    Future<void> Function() action,
  ) {
    final previous = _locks[key] ?? Future<void>.value();
    final next = previous.catchError((_) {}).then((_) => action());
    _locks[key] = next;
    next.whenComplete(() {
      if (identical(_locks[key], next)) _locks.remove(key);
    }).ignore();
    return next;
  }

  static Future<void> addMealItem({
    required String mealType,
    required String foodId,
    required String foodName,
    required String unitName,
    required double grams,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    String? amountUnit,
    String? itemType,
    String? amountLabel,
    int hydrationMl = 0,
    String? dateId,
  }) async {
    const maxText = InputLimits.shortTextMaxChars;
    InputLimits.checkMealType(mealType);
    InputLimits.checkText(foodId, 'Besin kimliği', maxText, allowEmpty: false);
    InputLimits.checkText(foodName, 'Besin adı', maxText, allowEmpty: false);
    InputLimits.checkText(unitName, 'Birim', maxText);
    if (amountUnit != null) InputLimits.checkText(amountUnit, 'Birim', maxText);
    if (itemType != null) InputLimits.checkText(itemType, 'Tür', maxText);
    if (amountLabel != null) {
      InputLimits.checkText(amountLabel, 'Miktar etiketi', maxText);
    }
    InputLimits.itemGrams.check(grams);
    InputLimits.itemCalories.check(calories);
    InputLimits.itemMacro.check(protein);
    InputLimits.itemMacro.check(carbs);
    InputLimits.itemMacro.check(fat);
    InputLimits.itemHydrationMl.check(hydrationMl);

    await createDailyRecordIfNotExists(dateId);

    final itemRef = dailyRecordDoc(dateId)
        .collection('meals')
        .doc(mealType)
        .collection('items')
        .doc();

    await itemRef.set({
      'foodId': foodId,
      'foodName': foodName,
      'unitName': unitName,
      'grams': grams,
      'amountUnit': ?amountUnit,
      'itemType': ?itemType,
      'hydrationMl': hydrationMl,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'amountLabel': ?amountLabel,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await recalculateDailyNutrition(dateId);
  }

  static Future<void> deleteMealItem({
    required String mealType,
    required String itemId,
    String? dateId,
  }) async {
    InputLimits.checkMealType(mealType);
    await dailyRecordDoc(dateId)
        .collection('meals')
        .doc(mealType)
        .collection('items')
        .doc(itemId)
        .delete();

    await recalculateDailyNutrition(dateId);
  }

  static Future<void> recalculateDailyNutrition([String? dateId]) {
    return _runSerialized(
      dailyRecordDoc(dateId).path,
      () => _recalculateDailyNutritionUnlocked(dateId),
    );
  }

  static Future<void> _recalculateDailyNutritionUnlocked([String? dateId]) async {
    final mealTypes = ['Sabah', 'Öğle', 'Akşam', 'Ara Öğün'];

    int totalCalories = 0;
    int waterMl = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (final mealType in mealTypes) {
      final snapshot = await dailyRecordDoc(dateId)
          .collection('meals')
          .doc(mealType)
          .collection('items')
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();

        totalCalories += ((data['calories'] ?? 0) as num).toInt();
        waterMl += ((data['hydrationMl'] ?? 0) as num).toInt();
        totalProtein += ((data['protein'] ?? 0) as num).toDouble();
        totalCarbs += ((data['carbs'] ?? 0) as num).toDouble();
        totalFat += ((data['fat'] ?? 0) as num).toDouble();
      }
    }

    final currentDaily = await dailyRecordDoc(dateId).get();
    final currentDailyData = currentDaily.data() ?? <String, dynamic>{};
    final manualWaterMl = ((currentDailyData['manualWaterMl'] ?? 0) as num).toInt();
    waterMl += manualWaterMl;

    await dailyRecordDoc(dateId).set({
      'totalCalories': totalCalories,
      'waterMl': waterMl,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> addWorkout({
    required String workoutName,
    required int durationMinutes,
    required int burnedCalories,
    String? dateId,
  }) async {
    InputLimits.checkText(
      workoutName,
      'Antrenman adı',
      InputLimits.shortTextMaxChars,
      allowEmpty: false,
    );
    InputLimits.workoutMinutes.check(durationMinutes);
    InputLimits.workoutCalories.check(burnedCalories);

    await createDailyRecordIfNotExists(dateId);

    await dailyRecordDoc(dateId).collection('workouts').add({
      'workoutName': workoutName,
      'durationMinutes': durationMinutes,
      'burnedCalories': burnedCalories,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await recalculateDailyWorkoutCalories(dateId);
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> watchWorkouts([
    String? dateId,
  ]) {
    return dailyRecordDoc(dateId)
        .collection('workouts')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  static Future<void> deleteWorkout({
    required String workoutId,
    String? dateId,
  }) async {
    await dailyRecordDoc(dateId).collection('workouts').doc(workoutId).delete();

    await recalculateDailyWorkoutCalories(dateId);
  }

  static Future<void> recalculateDailyWorkoutCalories([String? dateId]) {
    return _runSerialized(
      '${dailyRecordDoc(dateId).path}/workouts',
      () => _recalculateDailyWorkoutCaloriesUnlocked(dateId),
    );
  }

  static Future<void> _recalculateDailyWorkoutCaloriesUnlocked([
    String? dateId,
  ]) async {
    final snapshot = await dailyRecordDoc(dateId).collection('workouts').get();

    int totalBurned = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      totalBurned += ((data['burnedCalories'] ?? 0) as num).toInt();
    }

    await dailyRecordDoc(dateId).set({
      'burnedCalories': totalBurned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}