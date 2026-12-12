/// Kullanıcı girdileri için izin verilen aralıklar.
///
/// Aynı sınırlar `firestore.rules` içinde de tanımlıdır. Biri değişirse diğeri
/// de güncellenmelidir. Asıl güvenlik sınırı kurallardır; buradaki kontrol
/// kullanıcıya anlaşılır hata mesajı göstermek içindir.
library;

class InvalidInputException implements Exception {
  const InvalidInputException(this.message);

  /// Kullanıcıya gösterilebilecek Türkçe açıklama.
  final String message;

  @override
  String toString() => message;
}

class NumRange {
  const NumRange(this.label, this.min, this.max, {this.unit = ''});

  final String label;
  final num min;
  final num max;
  final String unit;

  /// [value] aralık dışındaysa ya da sonlu bir sayı değilse hata fırlatır.
  void check(num value) {
    if (value.isNaN || value.isInfinite || value < min || value > max) {
      final suffix = unit.isEmpty ? '' : ' $unit';
      throw InvalidInputException(
        '$label ${_fmt(min)} ile ${_fmt(max)}$suffix arasında olmalı.',
      );
    }
  }

  /// `null` değere izin verir (alan boş bırakılabilir).
  void checkOptional(num? value) {
    if (value != null) check(value);
  }

  static String _fmt(num v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

/// Kayıt parolası politikası: en az 8 karakter, en az bir harf ve bir rakam.
/// Uygunsa null, değilse kullanıcıya gösterilecek mesajı döndürür.
///
/// Bu yalnızca istemci kontrolüdür; aynı politikayı sunucuda zorunlu kılmak
/// için Firebase Console > Authentication > Settings > Password policy
/// ayarı açılmalıdır.
String? passwordPolicyProblem(String password) {
  if (password.length < 8) return 'Şifre en az 8 karakter olmalı.';
  if (password.length > 128) return 'Şifre en fazla 128 karakter olabilir.';
  if (!RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]').hasMatch(password)) {
    return 'Şifre en az bir harf içermeli.';
  }
  if (!RegExp(r'[0-9]').hasMatch(password)) {
    return 'Şifre en az bir rakam içermeli.';
  }
  return null;
}

class InputLimits {
  InputLimits._();

  // Profil
  static const nameMaxChars = 60;
  static const genderMaxChars = 20;
  static const heightCm = NumRange('Boy', 50, 260, unit: 'cm');
  static const weightKg = NumRange('Kilo', 20, 400, unit: 'kg');
  static const age = NumRange('Yaş', 13, 120);

  // Hedefler
  static const stepGoal = NumRange('Adım hedefi', 1, 100000);
  static const waterGoalMl = NumRange('Su hedefi', 1, 10000, unit: 'ml');
  static const calorieGoal = NumRange('Kalori hedefi', 1, 10000, unit: 'kcal');
  static const macroGoal = NumRange('Makro hedefi', 0, 1000, unit: 'g');

  // Günlük kayıt
  static const stepCount = NumRange('Adım sayısı', 0, 200000);
  static const manualWaterMl = NumRange('Su miktarı', 0, 20000, unit: 'ml');
  static const waterDeltaMl = NumRange('Su değişimi', -5000, 5000, unit: 'ml');

  // Öğün kalemi
  // Besin veritabanındaki en büyük ölçü (900 kcal, 1500 ml) x 20 kat sığar.
  static const amountMultiplier = NumRange('Miktar', 0.01, 20);
  static const itemGrams = NumRange('Porsiyon miktarı', 0.01, 30000);
  static const itemCalories = NumRange('Kalori', 0, 20000, unit: 'kcal');
  static const itemMacro = NumRange('Makro değeri', 0, 3000, unit: 'g');
  static const itemHydrationMl = NumRange('Sıvı miktarı', 0, 30000, unit: 'ml');
  static const shortTextMaxChars = 100;

  // Antrenman (süre çarkı en fazla 24 sa 59 dk seçtirir)
  static const workoutMinutes = NumRange('Süre', 1, 1500, unit: 'dk');
  static const workoutCalories = NumRange('Yakılan kalori', 0, 20000, unit: 'kcal');

  /// Günlük toplamlar (öğün/antrenman toplamı) için üst sınır.
  static const dailyTotalMax = 10000000;

  static const mealTypes = ['Sabah', 'Öğle', 'Akşam', 'Ara Öğün'];

  static final RegExp _dateId = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static void checkText(String value, String label, int maxChars,
      {bool allowEmpty = true}) {
    if (!allowEmpty && value.trim().isEmpty) {
      throw InvalidInputException('$label boş olamaz.');
    }
    if (value.length > maxChars) {
      throw InvalidInputException('$label en fazla $maxChars karakter olabilir.');
    }
  }

  static void checkMealType(String mealType) {
    if (!mealTypes.contains(mealType)) {
      throw const InvalidInputException('Geçersiz öğün türü.');
    }
  }

  static void checkDateId(String dateId) {
    if (!_dateId.hasMatch(dateId)) {
      throw const InvalidInputException('Geçersiz tarih.');
    }
  }
}
