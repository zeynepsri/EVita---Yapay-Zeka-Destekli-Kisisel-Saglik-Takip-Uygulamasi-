import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/firestore_service.dart';
import '../services/input_limits.dart';
import '../theme/evita_theme.dart';
import 'evita_ai_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Color primaryPurple = const Color(0xFF6C5CE7);
  final Color softPurple = const Color(0xFFA29BFE);
  final Color accentMint = const Color(0xFF00B894);
  final Color darkText = const Color(0xFF2D2A40);
  final Color background = const Color(0xFFF8F7FF);
  final Color errorRed = const Color(0xFFE17055);

  int selectedIndex = 0;
  DateTime selectedDate = DateTime.now();

  List<FoodOption> allFoodOptions = [];
  bool isFoodDbLoading = true;
  String? foodDbErrorMessage;

  List<WorkoutOption> allWorkoutOptions = [];
  bool isWorkoutDbLoading = true;
  String? workoutDbErrorMessage;

  String get selectedDateId {
    final y = selectedDate.year.toString().padLeft(4, '0');
    final m = selectedDate.month.toString().padLeft(2, '0');
    final d = selectedDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool get isToday {
    final now = DateTime.now();
    return selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
  }

  @override
  void initState() {
    super.initState();
    _loadFoodDatabase();
    _loadWorkoutDatabase();
    FirestoreService.createDailyRecordIfNotExists(selectedDateId);
  }

  Future<void> _loadFoodDatabase() async {
    try {
      final jsonString = await rootBundle.loadString(
        'assets/data/firebase_food_database.json',
      );

      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        throw FormatException('JSON ana yapısı Map değil.');
      }

      final data = decoded;
      final foods = _asMap(data['foods']);
      final recipes = _asMap(data['recipes']);
      final measureOptions = _asMap(data['measure_options']);
      final aliases = _asMap(data['aliases']);

      final List<FoodOption> loaded = [];

      foods.forEach((foodId, rawFoodData) {
        final foodData = _asMap(rawFoodData);
        if (foodData.isEmpty) return;

        final foodName = (foodData['name_tr'] ?? '').toString().trim();
        if (foodName.isEmpty) return;

        final category = (foodData['category'] ?? '').toString();
        final itemType = (foodData['item_type'] ?? 'food').toString();
        final foodAliases = _readAliases(aliases[foodId]);
        final options = _asList(measureOptions[foodId]);

        for (final rawOption in options) {
          final option = _asMap(rawOption);
          if (option.isEmpty) continue;

          final grams = _nullableDouble(option['grams'] ?? option['grams_total']);
          final ml = _nullableDouble(option['ml']);
          final amountValue = grams ?? ml;
          if (amountValue == null || amountValue <= 0) continue;

          loaded.add(
            FoodOption(
              foodId: foodId,
              foodName: foodName,
              category: category,
              itemType: itemType,
              aliases: foodAliases,
              unitName: (option['unit_name'] ?? '').toString(),
              amountValue: amountValue,
              amountUnit: grams != null ? 'g' : 'ml',
              calories: _toInt(option['calories'] ?? option['calories_total']),
              protein: _toDouble(option['protein_g']),
              carbs: _toDouble(option['carbs_g']),
              fat: _toDouble(option['fat_g']),
            ),
          );
        }
      });

      recipes.forEach((recipeId, rawRecipeData) {
        final recipeData = _asMap(rawRecipeData);
        if (recipeData.isEmpty) return;

        final recipeName = (recipeData['name_tr'] ?? '').toString().trim();
        if (recipeName.isEmpty) return;

        final defaultServing = _asMap(recipeData['default_serving']);
        final nutrition = _asMap(recipeData['estimated_nutrition_per_serving']);

        final grams = _nullableDouble(defaultServing['grams']);
        final ml = _nullableDouble(defaultServing['ml']);
        final recipeAliases = [
          ..._readAliases(recipeData['aliases']),
          ..._readAliases(aliases[recipeId]),
        ];

        loaded.add(
          FoodOption(
            foodId: recipeId,
            foodName: recipeName,
            category: (recipeData['category'] ?? 'Yemek').toString(),
            itemType: (recipeData['item_type'] ?? 'recipe').toString(),
            aliases: recipeAliases,
            unitName: (defaultServing['unit_name'] ?? 'porsiyon').toString(),
            amountValue: grams ?? ml ?? 1,
            amountUnit: grams != null ? 'g' : (ml != null ? 'ml' : 'adet'),
            calories: _toInt(nutrition['calories']),
            protein: _toDouble(nutrition['protein_g']),
            carbs: _toDouble(nutrition['carbs_g']),
            fat: _toDouble(nutrition['fat_g']),
          ),
        );
      });

      loaded.sort((a, b) => a.foodName.compareTo(b.foodName));

      if (!mounted) return;
      setState(() {
        allFoodOptions = loaded;
        isFoodDbLoading = false;
        foodDbErrorMessage = loaded.isEmpty
            ? 'Besin veritabanı okundu ama listelenecek ölçü seçeneği bulunamadı.'
            : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        allFoodOptions = [];
        isFoodDbLoading = false;
        foodDbErrorMessage =
            'Besin veritabanı yüklenemedi. assets/data/firebase_food_database.json dosyasını ve pubspec.yaml asset tanımını kontrol et.';
      });
      if (kDebugMode) debugPrint('Besin veritabanı hatası: $e');
      _showSnack('Besin veritabanı yüklenemedi.');
    }
  }

  Future<void> _loadWorkoutDatabase() async {
    try {
      final jsonString = await rootBundle.loadString(
        'assets/data/workout_database.json',
      );

      final decoded = jsonDecode(jsonString);
      if (decoded is! List) {
        throw const FormatException('Antrenman JSON ana yapısı List değil.');
      }

      final loaded = decoded.map((rawItem) {
        final item = _asMap(rawItem);

        return WorkoutOption(
          id: (item['id'] ?? '').toString(),
          name: (item['name'] ?? '').toString(),
          category: (item['category'] ?? '').toString(),
          met: _toDouble(item['met']),
          caloriesPerHour70Kg: _toInt(item['caloriesPerHour70Kg']),
          intensity: (item['intensity'] ?? '').toString(),
          keywords: _asList(item['keywords'])
              .map((keyword) => keyword.toString())
              .toList(),
        );
      }).where((workout) {
        return workout.id.isNotEmpty && workout.name.isNotEmpty && workout.met > 0;
      }).toList();

      loaded.sort((a, b) => a.name.compareTo(b.name));

      if (!mounted) return;
      setState(() {
        allWorkoutOptions = loaded;
        isWorkoutDbLoading = false;
        workoutDbErrorMessage = loaded.isEmpty
            ? 'Antrenman veritabanı okundu ama listelenecek aktivite bulunamadı.'
            : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        allWorkoutOptions = [];
        isWorkoutDbLoading = false;
        workoutDbErrorMessage =
            'Antrenman veritabanı yüklenemedi. assets/data/workout_database.json dosyasını ve pubspec.yaml asset tanımını kontrol et.';
      });
      if (kDebugMode) debugPrint('Antrenman veritabanı hatası: $e');
      _showSnack('Antrenman veritabanı yüklenemedi.');
    }
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }

  static List<dynamic> _asList(dynamic value) {
    if (value is List) return value;
    return const [];
  }

  static String _normalizeSearch(String value) {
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

  static List<String> _readAliases(dynamic value) {
    if (value is List) {
      return value.map((item) => item.toString()).toList();
    }

    return const [];
  }

  static double? _nullableDouble(dynamic value) {
    if (value == null) return null;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value.replaceAll(',', '.'));
    return null;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value.replaceAll(',', '.')) ?? 0;
    return 0;
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.'))?.round() ?? 0;
    }
    return 0;
  }

  Future<void> _changeDate(int days) async {
    setState(() {
      selectedDate = selectedDate.add(Duration(days: days));
    });

    await FirestoreService.createDailyRecordIfNotExists(selectedDateId);
  }

  Future<void> _goToday() async {
    setState(() {
      selectedDate = DateTime.now();
    });

    await FirestoreService.createDailyRecordIfNotExists(selectedDateId);
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  void _showSnack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Bir Firestore yazma işlemini çalıştırır; doğrulama hatasında kullanıcıya
  /// nedenini, diğer hatalarda genel bir mesaj gösterir. Başarılıysa true döner.
  Future<bool> _runSave(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on InvalidInputException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      if (kDebugMode) debugPrint('Kaydetme hatası: $e');
      _showSnack('İşlem kaydedilemedi. Bağlantını kontrol edip tekrar dene.');
    }
    return false;
  }

  /// Virgüllü ondalıkları da kabul eden sayı okuyucu; boş alan için null.
  static double? _parseDecimal(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed.replaceAll(',', '.'));
  }

  /// Boş alan için null; dolu ama okunamayan alan için doğrulama hatası.
  static double? _readOptionalNumber(TextEditingController controller, String label) {
    if (controller.text.trim().isEmpty) return null;
    final value = _parseDecimal(controller.text);
    if (value == null) {
      throw InvalidInputException('$label için geçerli bir sayı gir.');
    }
    return value;
  }

  static int? _readOptionalInt(TextEditingController controller, String label) {
    final value = _readOptionalNumber(controller, label);
    if (value == null) return null;
    if (value != value.roundToDouble()) {
      throw InvalidInputException('$label tam sayı olmalı.');
    }
    return value.toInt();
  }

  static final List<TextInputFormatter> _integerInput = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(6),
  ];

  static final List<TextInputFormatter> _decimalInput = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    LengthLimitingTextInputFormatter(7),
  ];

  String _prettyDate() {
    const months = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];

    return '${selectedDate.day} ${months[selectedDate.month - 1]} ${selectedDate.year}';
  }

  String _formatAmount(double value) {
    if (value % 1 == 0) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  Map<String, List<FoodOption>> _groupFoodsById() {
    final groups = <String, List<FoodOption>>{};

    for (final food in allFoodOptions) {
      groups.putIfAbsent(food.foodId, () => []);
      groups[food.foodId]!.add(food);
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final palette = EvitaPalette.of(context);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            _nutritionPage(),
            _sportPage(),
            _profilePage(),
            EvitaAiPage(selectedDateId: selectedDateId),
          ],
        ),
      ),
      bottomNavigationBar: _bottomNavigationBar(),
    );
  }

  Widget _bottomNavigationBar() {
    final palette = EvitaPalette.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: palette.isDark ? 0.94 : 0.98),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (index) => setState(() => selectedIndex = index),
          selectedItemColor: palette.text,
          unselectedItemColor: palette.mutedText,
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w900),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_rounded),
              activeIcon: _NavActiveIcon(icon: Icons.restaurant_rounded),
              label: 'Beslenme',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center_rounded),
              activeIcon: _NavActiveIcon(icon: Icons.fitness_center_rounded),
              label: 'Spor',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              activeIcon: _NavActiveIcon(icon: Icons.person_rounded),
              label: 'Profil',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_rounded),
              activeIcon: _NavActiveIcon(icon: Icons.auto_awesome_rounded),
              label: 'EVita AI',
            ),
          ],
        ),
      ),
    );
  }

  Widget _nutritionPage() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.watchDailyRecord(selectedDateId),
      builder: (context, dailySnapshot) {
        final daily = dailySnapshot.data?.data() ?? {};

        final totalCalories = _toInt(daily['totalCalories']);
        final totalProtein = _toDouble(daily['totalProtein']);
        final totalCarbs = _toDouble(daily['totalCarbs']);
        final totalFat = _toDouble(daily['totalFat']);
        final waterMl = _toInt(daily['waterMl']);
        final burnedCalories = _toInt(daily['burnedCalories']);

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _topHeader(),
                    const SizedBox(height: 18),
                    _dateSelector(),
                    const SizedBox(height: 18),
                    _dailySummaryCard(
                      totalCalories: totalCalories,
                      totalProtein: totalProtein,
                      totalCarbs: totalCarbs,
                      totalFat: totalFat,
                      waterMl: waterMl,
                      burnedCalories: burnedCalories,
                    ),
                    const SizedBox(height: 16),
                    _reminderCard(waterMl: waterMl),
                    const SizedBox(height: 22),
                    _sectionTitle('Öğünlerim'),
                    const SizedBox(height: 12),
                    _mealCard('Sabah'),
                    _mealCard('Öğle'),
                    _mealCard('Akşam'),
                    _mealCard('Ara Öğün'),
                    const SizedBox(height: 22),
                    _sectionTitle('EVita AI'),
                    const SizedBox(height: 12),
                    _aiCard(totalProtein),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _topHeader() {
    final user = FirebaseAuth.instance.currentUser;
    final palette = EvitaPalette.of(context);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.watchUser(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final profile = data['profile'] as Map<String, dynamic>? ?? {};
        final name = profile['name']?.toString();
        final displayName = name == null || name.isEmpty
            ? user?.email ?? 'Zeynep'
            : name;

        return Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.primary, palette.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.32),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EVita',
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Merhaba $displayName 👋',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    palette.isDark
                        ? 'Bugün kendine iyi bakma zamanı!'
                        : 'Bugün hedeflerine bir adım daha yaklaşıyorsun.',
                    style: TextStyle(
                      color: palette.mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: _signOut,
              icon: Icon(Icons.logout_rounded, color: palette.mutedText),
            ),
          ],
        );
      },
    );
  }

  Widget _dateSelector() {
    final palette = EvitaPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          _roundIconButton(
            icon: Icons.chevron_left_rounded,
            onTap: () => _changeDate(-1),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  isToday ? 'Bugün' : 'Seçili Gün',
                  style: TextStyle(
                    color: palette.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _prettyDate(),
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          _roundIconButton(
            icon: Icons.chevron_right_rounded,
            onTap: () => _changeDate(1),
          ),
          if (!isToday) ...[
            const SizedBox(width: 6),
            TextButton(
              onPressed: _goToday,
              child: const Text('Bugün'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _roundIconButton({required IconData icon, required VoidCallback onTap}) {
    final palette = EvitaPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: palette.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        child: Icon(icon, color: palette.text),
      ),
    );
  }

  Widget _dailySummaryCard({
    required int totalCalories,
    required double totalProtein,
    required double totalCarbs,
    required double totalFat,
    required int waterMl,
    required int burnedCalories,
  }) {
    final palette = EvitaPalette.of(context);
    const calorieGoal = 1850;
    final caloriePercent = (totalCalories / calorieGoal).clamp(0.0, 1.0);
    final remaining = (calorieGoal - totalCalories).clamp(0, calorieGoal);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
        gradient: palette.isDark
            ? LinearGradient(
                colors: [
                  palette.surfaceAlt.withValues(alpha: 0.95),
                  palette.surface.withValues(alpha: 0.98),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up_rounded, color: palette.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Günlük Özet',
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                'Detaylar',
                style: TextStyle(
                  color: palette.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: palette.primary),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 138,
                height: 138,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 132,
                      height: 132,
                      child: CircularProgressIndicator(
                        value: caloriePercent,
                        strokeWidth: 12,
                        strokeCap: StrokeCap.round,
                        backgroundColor: palette.isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : palette.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: (burnedCalories / 600).clamp(0.0, 1.0),
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(palette.mint),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'KALORİ',
                          style: TextStyle(
                            color: palette.mutedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$totalCalories',
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 31,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '/ $calorieGoal kcal',
                          style: TextStyle(
                            color: palette.mutedText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      totalCalories == 0
                          ? 'Bugün kayıt bekleniyor'
                          : 'Harika gidiyorsun! 💜',
                      style: TextStyle(
                        color: palette.mint,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hedefine $remaining kcal kaldı.',
                      style: TextStyle(color: palette.mutedText),
                    ),
                    const SizedBox(height: 16),
                    _macroLine('Protein', totalProtein, 120),
                    _macroLine('Yağ', totalFat, 70),
                    _macroLine('Karbonhidrat', totalCarbs, 250),
                    _macroLine('Harcanan Kalori', burnedCalories.toDouble(), 600, unit: 'kcal'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroLine(String title, double value, double goal, {String unit = 'g'}) {
    final palette = EvitaPalette.of(context);
    final percent = goal == 0 ? 0.0 : (value / goal).clamp(0.0, 1.0);
    final color = title == 'Protein'
        ? palette.mint
        : title == 'Yağ'
            ? palette.orange
            : title == 'Harcanan Kalori'
                ? const Color(0xFF4EA8FF)
                : palette.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)} $unit',
                style: TextStyle(
                  color: palette.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 7,
              backgroundColor: palette.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : palette.surfaceAlt,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminderCard({required int waterMl}) {
    final palette = EvitaPalette.of(context);
    const goalMl = 2000;
    final currentCups = (waterMl / 250).round();
    const targetCups = goalMl ~/ 250;
    final percent = (waterMl / goalMl).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          _smallIcon(Icons.notifications_active_rounded, palette.mint),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hatırlatma',
                  style: TextStyle(
                    color: palette.mint,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Su içmeyi unutma!',
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Günlük su hedefin 2L. Bugün $currentCups/$targetCups bardak.',
                  style: TextStyle(color: palette.mutedText),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: waterMl <= 0
                            ? null
                            : () => _runSave(
                                  () => FirestoreService.addWater(
                                    deltaMl: -250,
                                    dateId: selectedDateId,
                                  ),
                                ),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: palette.red,
                          side: BorderSide(color: palette.red.withValues(alpha: 0.45)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Icon(Icons.remove_rounded),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _runSave(
                          () => FirestoreService.addWater(
                            deltaMl: 250,
                            dateId: selectedDateId,
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Su İçtim'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.mint,
                          side: BorderSide(color: palette.mint.withValues(alpha: 0.55)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: percent,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: palette.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : palette.surfaceAlt,
                  valueColor: AlwaysStoppedAnimation<Color>(palette.mint),
                ),
                Icon(Icons.water_drop_rounded, color: palette.mint, size: 30),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mealCard(String mealType) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.watchMealItems(
        mealType: mealType,
        dateId: selectedDateId,
      ),
      builder: (context, snapshot) {
        final palette = EvitaPalette.of(context);
        final docs = snapshot.data?.docs ?? [];
        final mealCalories = docs.fold<int>(0, (total, doc) {
          return total + _toInt(doc.data()['calories']);
        });
        final mealIcon = mealType == 'Sabah'
            ? Icons.wb_sunny_rounded
            : mealType == 'Öğle'
                ? Icons.light_mode_rounded
                : mealType == 'Akşam'
                    ? Icons.nightlight_round
                    : Icons.eco_rounded;
        final mealColor = mealType == 'Sabah'
            ? Colors.amber
            : mealType == 'Öğle'
                ? palette.orange
                : mealType == 'Akşam'
                    ? palette.secondary
                    : Colors.green;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: palette.border),
            boxShadow: [
              BoxShadow(
                color: palette.shadow,
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _smallIcon(mealIcon, mealColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mealType,
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          docs.isEmpty ? 'Öğününü eklemedin' : '${docs.length} besin eklendi',
                          style: TextStyle(color: palette.mutedText),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$mealCalories kcal',
                    style: TextStyle(
                      color: palette.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              if (docs.isNotEmpty) ...[
                const SizedBox(height: 12),
                Column(
                  children: docs.map((doc) {
                    final data = doc.data();

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${data['foodName']} (${data['unitName']})',
                        style: TextStyle(
                          color: palette.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${data['amountLabel'] ?? '${_toDouble(data['grams']).toStringAsFixed(1)} g'} • '
                        'P: ${_toDouble(data['protein']).toStringAsFixed(1)}g  '
                        'K: ${_toDouble(data['carbs']).toStringAsFixed(1)}g  '
                        'Y: ${_toDouble(data['fat']).toStringAsFixed(1)}g',
                        style: TextStyle(color: palette.mutedText),
                      ),
                      trailing: IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: palette.red,
                        ),
                        onPressed: () => _runSave(
                          () => FirestoreService.deleteMealItem(
                            mealType: mealType,
                            itemId: doc.id,
                            dateId: selectedDateId,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openFoodSearch(mealType),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ekle'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openFoodSearch(String mealType) {
    String search = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            final palette = EvitaPalette.of(context);
            final query = _normalizeSearch(search);
            final foodGroups = _groupFoodsById();

            final filteredFoodIds = foodGroups.keys.where((foodId) {
              final firstFood = foodGroups[foodId]!.first;

              return firstFood.searchText.contains(query);
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.mutedText.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '$mealType için besin seç',
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    style: TextStyle(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                    ),
                    cursorColor: palette.primary,
                    onChanged: (value) {
                      modalSetState(() => search = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Un, yumurta, süt, tavuk...',
                      hintStyle: TextStyle(
                        color: palette.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: palette.primary,
                      ),
                      filled: true,
                      fillColor: palette.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: isFoodDbLoading
                        ? const Center(child: CircularProgressIndicator())
                        : filteredFoodIds.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    foodDbErrorMessage ?? 'Besin bulunamadı.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: filteredFoodIds.length,
                                itemBuilder: (context, index) {
                                  final foodId = filteredFoodIds[index];
                                  final options = foodGroups[foodId]!;
                                  final firstFood = options.first;

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: palette.surface,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(color: palette.border),
                                    ),
                                    child: ListTile(
                                      textColor: palette.text,
                                      iconColor: palette.primary,
                                      leading: _smallIcon(
                                        Icons.restaurant_rounded,
                                        palette.primary,
                                      ),
                                      title: Text(
                                        firstFood.foodName,
                                        style: TextStyle(
                                          color: palette.text,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${firstFood.category} • ${options.length} ölçü seçeneği',
                                        style: TextStyle(
                                          color: palette.mutedText,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      trailing: Icon(
                                        Icons.chevron_right_rounded,
                                        color: palette.primary,
                                      ),
                                      onTap: () {
                                        Navigator.pop(context);
                                        _openFoodAmountSheet(
                                          mealType: mealType,
                                          options: options,
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openFoodAmountSheet({
    required String mealType,
    required List<FoodOption> options,
  }) {
    FoodOption selectedOption = options.first;
    final amountController = TextEditingController(text: '1');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            final palette = EvitaPalette.of(context);
            // Okunamayan miktar 0 sayılır ve "Öğüne Ekle" uyarı verir;
            // eskiden sessizce 1 kabul ediliyordu.
            final amount = _parseDecimal(amountController.text) ?? 0;

            final totalAmount = selectedOption.amountValue * amount;
            final totalCalories = (selectedOption.calories * amount).round();
            final totalProtein = selectedOption.protein * amount;
            final totalCarbs = selectedOption.carbs * amount;
            final totalFat = selectedOption.fat * amount;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(34),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 46,
                          height: 5,
                          decoration: BoxDecoration(
                            color: palette.mutedText.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        selectedOption.foodName,
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        selectedOption.category,
                        style: TextStyle(
                          color: palette.mutedText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: amountController,
                        style: TextStyle(
                          color: palette.text,
                          fontWeight: FontWeight.w700,
                        ),
                        cursorColor: palette.primary,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: _decimalInput,
                        onChanged: (_) => modalSetState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Miktar',
                          hintText: 'Örn: 1, 2, 0.5',
                          filled: true,
                          fillColor: palette.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: palette.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: palette.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: palette.primary, width: 1.4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<FoodOption>(
                        initialValue: selectedOption,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Ölçü cinsi',
                          filled: true,
                          fillColor: palette.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: palette.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: palette.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: palette.primary, width: 1.4),
                          ),
                        ),
                        dropdownColor: palette.surface,
                        style: TextStyle(
                          color: palette.text,
                          fontWeight: FontWeight.w700,
                        ),
                        items: options.map((option) {
                          return DropdownMenuItem(
                            value: option,
                            child: Text(
                              '${option.unitName} (${option.amountText})',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          modalSetState(() {
                            selectedOption = value;
                          });
                        },
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: palette.shadow,
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hesaplanan Değer',
                              style: TextStyle(
                                color: palette.text,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _nutritionPreviewRow(
                              selectedOption.amountTitle,
                              '${totalAmount.toStringAsFixed(1)} ${selectedOption.amountUnit}',
                            ),
                            _nutritionPreviewRow(
                              'Kalori',
                              '$totalCalories kcal',
                            ),
                            _nutritionPreviewRow(
                              'Protein',
                              '${totalProtein.toStringAsFixed(1)} g',
                            ),
                            _nutritionPreviewRow(
                              'Karbonhidrat',
                              '${totalCarbs.toStringAsFixed(1)} g',
                            ),
                            _nutritionPreviewRow(
                              'Yağ',
                              '${totalFat.toStringAsFixed(1)} g',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (amount <= 0) {
                              _showSnack('Lütfen geçerli bir miktar gir.');
                              return;
                            }
                            try {
                              InputLimits.amountMultiplier.check(amount);
                            } on InvalidInputException catch (e) {
                              _showSnack(e.message);
                              return;
                            }

                            final saved = await _runSave(
                              () => FirestoreService.addMealItem(
                              mealType: mealType,
                              foodId: selectedOption.foodId,
                              foodName: selectedOption.foodName,
                              unitName:
                                  '${_formatAmount(amount)} x ${selectedOption.unitName}',
                              grams: totalAmount,
                              amountUnit: selectedOption.amountUnit,
                              itemType: selectedOption.itemType,
                              amountLabel:
                                  '${totalAmount.toStringAsFixed(1)} ${selectedOption.amountUnit}',
                              hydrationMl: selectedOption.countsAsWater
                                  ? totalAmount.round()
                                  : 0,
                              calories: totalCalories,
                              protein: totalProtein,
                              carbs: totalCarbs,
                              fat: totalFat,
                              dateId: selectedDateId,
                              ),
                            );

                            if (saved && context.mounted) Navigator.pop(context);
                          },
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Öğüne Ekle'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryPurple,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _nutritionPreviewRow(String title, String value) {
    final palette = EvitaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: palette.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: palette.text,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sportPage() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.watchUser(),
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data?.data() ?? {};
        final goals = userData['goals'] as Map<String, dynamic>? ?? {};
        final stepGoal = goals['dailyStepGoal'];

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirestoreService.watchDailyRecord(selectedDateId),
          builder: (context, dailySnapshot) {
            final daily = dailySnapshot.data?.data() ?? {};
            final stepCount = daily['stepCount'];
            final burnedCalories = daily['burnedCalories'];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _pageTitle('Spor'),
                  const SizedBox(height: 16),
                  _dateSelector(),
                  const SizedBox(height: 18),
                  _editableInfoCard(
                    icon: Icons.flag_rounded,
                    title: 'Günlük Adım Hedefi',
                    value: stepGoal == null
                        ? 'Henüz hedef belirlenmedi.'
                        : '$stepGoal adım',
                    color: primaryPurple,
                    onTap: () => _openGoalDialog(),
                  ),
                  const SizedBox(height: 14),
                  _editableInfoCard(
                    icon: Icons.directions_walk_rounded,
                    title: 'Bugünkü Adım Sayısı',
                    value: stepCount == null
                        ? 'Henüz adım sayısı girilmedi.'
                        : '$stepCount adım',
                    color: accentMint,
                    onTap: () => _openDailyStepDialog(),
                  ),
                  const SizedBox(height: 14),
                  _editableInfoCard(
                    icon: Icons.local_fire_department_rounded,
                    title: 'Yakılan Kalori / Antrenman Ekle',
                    value: burnedCalories == null
                        ? 'Henüz antrenman eklenmedi.'
                        : '$burnedCalories kcal',
                    color: errorRed,
                    onTap: _openWorkoutSearch,
                  ),
                  const SizedBox(height: 14),
                  _workoutHistoryCard(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _profilePage() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.watchUser(),
      builder: (context, snapshot) {
        final palette = EvitaPalette.of(context);
        final data = snapshot.data?.data() ?? {};
        final profile = data['profile'] as Map<String, dynamic>? ?? {};
        final goals = data['goals'] as Map<String, dynamic>? ?? {};
        final user = FirebaseAuth.instance.currentUser;
        final displayName = profile['name']?.toString().isNotEmpty == true
            ? profile['name'].toString()
            : 'Zeynep Begüm';

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pageTitle('Profil'),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: palette.border),
                  gradient: palette.isDark
                      ? LinearGradient(
                          colors: [palette.surfaceAlt, palette.surface],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [palette.primary, palette.secondary],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.primary.withValues(alpha: 0.35),
                            blurRadius: 22,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: CircleAvatar(
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.person_rounded,
                            color: palette.surface,
                            size: 46,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            user?.email ?? 'EVita kullanıcısı',
                            style: TextStyle(color: palette.mutedText),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _profileChip(Icons.local_fire_department_rounded, '${goals['dailyCalorieGoal'] ?? '-'} kcal'),
                              _profileChip(Icons.water_drop_rounded, '${goals['dailyWaterGoalMl'] ?? 2000} ml'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _editableInfoCard(
                icon: Icons.flag_rounded,
                title: 'Hedeflerim',
                value:
                    'Kalori: ${goals['dailyCalorieGoal'] ?? '-'} kcal • Protein: ${goals['dailyProteinGoal'] ?? '-'} g',
                color: palette.primary,
                onTap: () => _openNutritionGoalsDialog(goals),
              ),
              const SizedBox(height: 14),
              _editableInfoCard(
                icon: Icons.person_outline_rounded,
                title: 'Kişisel Bilgiler',
                value:
                    'Boy: ${profile['heightCm'] ?? '-'} cm • Kilo: ${profile['weightKg'] ?? '-'} kg • Yaş: ${profile['age'] ?? '-'}',
                color: palette.mint,
                onTap: () => _openProfileDialog(profile),
              ),
              const SizedBox(height: 14),
              _themeCard(),
              const SizedBox(height: 14),
              _editableInfoCard(
                icon: Icons.water_drop_rounded,
                title: 'Su Hatırlatmaları',
                value: 'Ana sayfada günlük su hatırlatıcısı aktif.',
                color: const Color(0xFF4EA8FF),
                onTap: () => _showSnack('Su hatırlatıcısı ana sayfaya eklendi.'),
              ),
              const SizedBox(height: 14),
              _editableInfoCard(
                icon: Icons.logout_rounded,
                title: 'Çıkış Yap',
                value: 'Hesabından güvenli şekilde çıkış yap.',
                color: palette.red,
                onTap: _signOut,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _profileChip(IconData icon, String text) {
    final palette = EvitaPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: palette.secondary, size: 16),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: palette.text,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeCard() {
    final palette = EvitaPalette.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 16,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _smallIcon(Icons.palette_rounded, palette.secondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Görünüm ve Tema',
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Uygulama görünümünü özelleştir.',
                      style: TextStyle(color: palette.mutedText),
                    ),
                  ],
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, color: palette.mutedText),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _themeOption(
                  icon: Icons.phone_android_rounded,
                  title: 'Cihaz',
                  selected: EvitaThemeController.mode.value == ThemeMode.system,
                  onTap: () => setState(() => EvitaThemeController.setSystem()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _themeOption(
                  icon: Icons.wb_sunny_rounded,
                  title: 'Aydınlık',
                  selected: EvitaThemeController.mode.value == ThemeMode.light,
                  onTap: () => setState(() => EvitaThemeController.setDark(false)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _themeOption(
                  icon: Icons.nightlight_round,
                  title: 'Karanlık',
                  selected: EvitaThemeController.mode.value == ThemeMode.dark,
                  onTap: () => setState(() => EvitaThemeController.setDark(true)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _themeOption({
    required IconData icon,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final palette = EvitaPalette.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? palette.primary.withValues(alpha: 0.16) : palette.surfaceAlt,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? palette.primary : palette.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? palette.primary : palette.mutedText),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  color: selected ? palette.primary : palette.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle_rounded, color: palette.primary, size: 18),
            ],
          ],
        ),
      ),
    );
  }

  Widget _aiCard(double protein) {
    final palette = EvitaPalette.of(context);
    final message = protein < 40
        ? 'Bugün protein alımın düşük görünüyor. Sana özel öğün ve tarif önerisi için EVita AI ile konuşabilirsin.'
        : 'Protein alımın iyi görünüyor. Su tüketimini ve hareket hedefini de kontrol etmeyi unutma.';

    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: () => setState(() => selectedIndex = 3),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: palette.isDark
                ? [const Color(0xFF19113A), const Color(0xFF0D1324)]
                : [const Color(0xFFF2ECFF), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: palette.primary.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: palette.primary.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [palette.primary, palette.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.35),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Icon(Icons.smart_toy_rounded, color: palette.surface, size: 34),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'EVita AI',
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: palette.primary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'BETA',
                          style: TextStyle(
                            color: palette.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Beslenme, öğün ve spor asistanın',
                    style: TextStyle(
                      color: palette.text,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: TextStyle(
                      color: palette.mutedText,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: palette.primary,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'EVita AI ile Sohbet Et',
                      style: TextStyle(
                        color: palette.surface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editableInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    final palette = EvitaPalette.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: palette.border),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: 16,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          children: [
            _smallIcon(icon, color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: palette.text,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(color: palette.mutedText),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: palette.mutedText),
          ],
        ),
      ),
    );
  }

  Widget _smallIcon(IconData icon, Color color) {
    final palette = EvitaPalette.of(context);
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Icon(icon, color: color),
    );
  }

  Widget _pageTitle(String title) {
    final palette = EvitaPalette.of(context);
    return Text(
      title,
      style: TextStyle(
        color: palette.text,
        fontSize: 30,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _sectionTitle(String title) {
    final palette = EvitaPalette.of(context);
    return Row(
      children: [
        Icon(Icons.restaurant_menu_rounded, color: palette.mutedText),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: palette.text,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _workoutHistoryCard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirestoreService.watchWorkouts(selectedDateId),
      builder: (context, snapshot) {
        final palette = EvitaPalette.of(context);
        final docs = snapshot.data?.docs ?? [];

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: palette.border),
            boxShadow: [
              BoxShadow(
                color: palette.shadow,
                blurRadius: 16,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _smallIcon(Icons.history_rounded, palette.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Bugünkü Antrenmanlar',
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (docs.isEmpty)
                Text(
                  'Bugün için henüz antrenman eklenmedi.',
                  style: TextStyle(color: palette.mutedText),
                )
              else
                Column(
                  children: docs.map((doc) {
                    final data = doc.data();
                    final durationMinutes = _toInt(data['durationMinutes']);
                    final hours = durationMinutes ~/ 60;
                    final minutes = durationMinutes % 60;
                    final durationText = hours > 0
                        ? '$hours sa ${minutes.toString().padLeft(2, '0')} dk'
                        : '$minutes dk';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        data['workoutName']?.toString() ?? 'Antrenman',
                        style: TextStyle(
                          color: palette.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        durationText,
                        style: TextStyle(color: palette.mutedText),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${_toInt(data['burnedCalories'])} kcal',
                            style: TextStyle(
                              color: palette.red,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: palette.red,
                            ),
                            onPressed: () => _runSave(
                              () => FirestoreService.deleteWorkout(
                                workoutId: doc.id,
                                dateId: selectedDateId,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<double> _getUserWeightForWorkoutCalculation() async {
    try {
      final snapshot = await FirestoreService.userDoc().get();
      final data = snapshot.data() ?? {};
      final profile = data['profile'] as Map<String, dynamic>? ?? {};
      final weight = _nullableDouble(profile['weightKg']);

      if (weight != null && weight > 0) return weight;
    } catch (_) {}

    return 70.0;
  }

  void _openWorkoutSearch() {
    String search = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            final palette = EvitaPalette.of(context);
            final query = _normalizeSearch(search);
            final filteredWorkouts = allWorkoutOptions.where((workout) {
              return workout.searchText.contains(query);
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.mutedText.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Antrenman seç',
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    style: TextStyle(
                      color: palette.text,
                      fontWeight: FontWeight.w800,
                    ),
                    cursorColor: palette.primary,
                    onChanged: (value) {
                      modalSetState(() => search = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Yürüyüş, koşu, pilates, futbol...',
                      hintStyle: TextStyle(
                        color: palette.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: palette.primary,
                      ),
                      filled: true,
                      fillColor: palette.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: isWorkoutDbLoading
                        ? const Center(child: CircularProgressIndicator())
                        : filteredWorkouts.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    workoutDbErrorMessage ??
                                        'Antrenman bulunamadı.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: filteredWorkouts.length,
                                itemBuilder: (context, index) {
                                  final workout = filteredWorkouts[index];

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: palette.surface,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(color: palette.border),
                                    ),
                                    child: ListTile(
                                      textColor: palette.text,
                                      iconColor: palette.primary,
                                      leading: _smallIcon(
                                        Icons.fitness_center_rounded,
                                        errorRed,
                                      ),
                                      title: Text(
                                        workout.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.text,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${workout.category} • 70 kg için ${workout.caloriesPerHour70Kg} kcal/saat',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.mutedText,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      trailing: Icon(
                                        Icons.chevron_right_rounded,
                                        color: palette.primary,
                                      ),
                                      onTap: () async {
                                        Navigator.pop(context);
                                        final weightKg =
                                            await _getUserWeightForWorkoutCalculation();
                                        if (!mounted) return;

                                        _openWorkoutDurationSheet(
                                          workout: workout,
                                          weightKg: weightKg,
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openWorkoutDurationSheet({
    required WorkoutOption workout,
    required double weightKg,
  }) {
    int selectedHours = 1;
    int selectedMinutes = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            final palette = EvitaPalette.of(context);
            final durationHours = selectedHours + (selectedMinutes / 60.0);
            final burnedCalories = (workout.met * weightKg * durationHours).round();

            return Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 46,
                      height: 5,
                      decoration: BoxDecoration(
                        color: palette.mutedText.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    workout.name,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${workout.category} • MET ${workout.met.toStringAsFixed(1)} • Hesap kilosu: ${weightKg.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      color: palette.mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      border: Border.all(color: palette.border),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Süre seç',
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _durationWheel(
                                itemCount: 25,
                                selectedValue: selectedHours,
                                labelBuilder: (value) => '$value saat',
                                onSelectedItemChanged: (value) {
                                  modalSetState(() => selectedHours = value);
                                },
                              ),
                            ),
                            Expanded(
                              child: _durationWheel(
                                itemCount: 60,
                                selectedValue: selectedMinutes,
                                labelBuilder: (value) =>
                                    '${value.toString().padLeft(2, '0')} dk',
                                onSelectedItemChanged: (value) {
                                  modalSetState(() => selectedMinutes = value);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      border: Border.all(color: palette.border),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _smallIcon(Icons.local_fire_department_rounded, errorRed),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hesaplanan yakım',
                                style: TextStyle(
                                  color: palette.mutedText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '$burnedCalories kcal',
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final durationMinutes =
                            (selectedHours * 60) + selectedMinutes;

                        if (durationMinutes <= 0) {
                          _showSnack('Lütfen en az 1 dakika süre seç.');
                          return;
                        }

                        final saved = await _runSave(
                          () => FirestoreService.addWorkout(
                            workoutName: workout.name,
                            durationMinutes: durationMinutes,
                            burnedCalories: burnedCalories,
                            dateId: selectedDateId,
                          ),
                        );

                        if (saved && context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Yakılan Kaloriye Ekle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _durationWheel({
    required int itemCount,
    required int selectedValue,
    required String Function(int value) labelBuilder,
    required ValueChanged<int> onSelectedItemChanged,
  }) {
    return SizedBox(
      height: 150,
      child: ListWheelScrollView.useDelegate(
        controller: FixedExtentScrollController(initialItem: selectedValue),
        itemExtent: 42,
        perspective: 0.004,
        diameterRatio: 1.35,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onSelectedItemChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: itemCount,
          builder: (context, index) {
            final palette = EvitaPalette.of(context);
            return Center(
              child: Text(
                labelBuilder(index),
                style: TextStyle(
                  color: palette.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openGoalDialog() async {
    final controller = TextEditingController();

    await _numberDialog(
      title: 'Günlük adım hedefi',
      hint: 'Örn: 8000',
      controller: controller,
      onSave: () => _runSave(() async {
        final value = _readOptionalInt(controller, 'Adım hedefi');
        if (value == null) {
          throw const InvalidInputException('Lütfen bir adım hedefi gir.');
        }
        await FirestoreService.updateGoals(dailyStepGoal: value);
      }),
    );
  }

  Future<void> _openDailyStepDialog() async {
    final controller = TextEditingController();

    await _numberDialog(
      title: 'Bugünkü adım sayısı',
      hint: 'Örn: 5200',
      controller: controller,
      onSave: () => _runSave(() async {
        final value = _readOptionalInt(controller, 'Adım sayısı');
        if (value == null) {
          throw const InvalidInputException('Lütfen adım sayısını gir.');
        }
        await FirestoreService.updateDailySteps(
          stepCount: value,
          dateId: selectedDateId,
        );
      }),
    );
  }

  /// [onSave] true dönerse diyalog kapanır; false dönerse (hatalı giriş)
  /// açık kalır ki kullanıcı değeri düzeltebilsin.
  Future<void> _numberDialog({
    required String title,
    required String hint,
    required TextEditingController controller,
    required Future<bool> Function() onSave,
  }) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: _integerInput,
            decoration: InputDecoration(hintText: hint),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final saved = await onSave();
                if (saved && context.mounted) Navigator.pop(context);
              },
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openProfileDialog(Map<String, dynamic> profile) async {
    final name = TextEditingController(text: profile['name']?.toString() ?? '');
    final height = TextEditingController(
      text: profile['heightCm']?.toString() ?? '',
    );
    final weight = TextEditingController(
      text: profile['weightKg']?.toString() ?? '',
    );
    final age = TextEditingController(text: profile['age']?.toString() ?? '');

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Profil Bilgileri'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: name,
                  maxLength: InputLimits.nameMaxChars,
                  decoration: const InputDecoration(labelText: 'Ad Soyad'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: height,
                  keyboardType: TextInputType.number,
                  inputFormatters: _integerInput,
                  decoration: const InputDecoration(labelText: 'Boy cm'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: _decimalInput,
                  decoration: const InputDecoration(labelText: 'Kilo kg'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: age,
                  keyboardType: TextInputType.number,
                  inputFormatters: _integerInput,
                  decoration: const InputDecoration(labelText: 'Yaş'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final saved = await _runSave(
                  () => FirestoreService.updateProfile(
                    name: name.text.trim(),
                    heightCm: _readOptionalInt(height, 'Boy'),
                    weightKg: _readOptionalNumber(weight, 'Kilo'),
                    age: _readOptionalInt(age, 'Yaş'),
                  ),
                );

                if (saved && context.mounted) Navigator.pop(context);
              },
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openNutritionGoalsDialog(Map<String, dynamic> goals) async {
    final calorie = TextEditingController(
      text: goals['dailyCalorieGoal']?.toString() ?? '',
    );
    final protein = TextEditingController(
      text: goals['dailyProteinGoal']?.toString() ?? '',
    );
    final carb = TextEditingController(
      text: goals['dailyCarbGoal']?.toString() ?? '',
    );
    final fat = TextEditingController(
      text: goals['dailyFatGoal']?.toString() ?? '',
    );
    final water = TextEditingController(
      text: goals['dailyWaterGoalMl']?.toString() ?? '',
    );

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Beslenme Hedefleri'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: calorie,
                  keyboardType: TextInputType.number,
                  inputFormatters: _integerInput,
                  decoration: const InputDecoration(
                    labelText: 'Günlük kalori hedefi',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: protein,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _decimalInput,
                  decoration: const InputDecoration(
                    labelText: 'Protein hedefi g',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: carb,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _decimalInput,
                  decoration: const InputDecoration(
                    labelText: 'Karbonhidrat hedefi g',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: fat,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: _decimalInput,
                  decoration: const InputDecoration(
                    labelText: 'Yağ hedefi g',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: water,
                  keyboardType: TextInputType.number,
                  inputFormatters: _integerInput,
                  decoration: const InputDecoration(
                    labelText: 'Su hedefi ml',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final saved = await _runSave(
                  () => FirestoreService.updateGoals(
                    dailyCalorieGoal: _readOptionalInt(calorie, 'Kalori hedefi'),
                    dailyProteinGoal: _readOptionalNumber(protein, 'Protein hedefi'),
                    dailyCarbGoal: _readOptionalNumber(carb, 'Karbonhidrat hedefi'),
                    dailyFatGoal: _readOptionalNumber(fat, 'Yağ hedefi'),
                    dailyWaterGoalMl: _readOptionalInt(water, 'Su hedefi'),
                  ),
                );

                if (saved && context.mounted) Navigator.pop(context);
              },
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
  }
}

class WorkoutOption {
  final String id;
  final String name;
  final String category;
  final double met;
  final int caloriesPerHour70Kg;
  final String intensity;
  final List<String> keywords;

  WorkoutOption({
    required this.id,
    required this.name,
    required this.category,
    required this.met,
    required this.caloriesPerHour70Kg,
    required this.intensity,
    required this.keywords,
  });

  String get searchText {
    final rawText = [
      name,
      category,
      intensity,
      ...keywords,
    ].join(' ');

    return _HomePageState._normalizeSearch(rawText);
  }
}

class FoodOption {
  final String foodId;
  final String foodName;
  final String category;
  final String itemType;
  final List<String> aliases;
  final String unitName;
  final double amountValue;
  final String amountUnit;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  FoodOption({
    required this.foodId,
    required this.foodName,
    required this.category,
    required this.itemType,
    required this.aliases,
    required this.unitName,
    required this.amountValue,
    required this.amountUnit,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  String get amountText => '${amountValue.toStringAsFixed(0)} $amountUnit';

  String get amountTitle => amountUnit == 'ml' ? 'Hacim' : 'Gram';

  bool get countsAsWater {
    final normalizedName = _HomePageState._normalizeSearch(foodName);
    return normalizedName == 'su' && amountUnit == 'ml';
  }

  String get searchText {
    final rawText = [
      foodName,
      category,
      itemType,
      ...aliases,
    ].join(' ');

    return _HomePageState._normalizeSearch(rawText);
  }
}


class _NavActiveIcon extends StatelessWidget {
  const _NavActiveIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = EvitaPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [palette.primary, palette.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: palette.primary.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white),
    );
  }
}
