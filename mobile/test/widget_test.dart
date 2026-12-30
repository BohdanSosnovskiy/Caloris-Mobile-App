import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plate/data/local/app_database.dart';
import 'package:smart_plate/domain/engines/nutrition_calculator.dart';
import 'package:smart_plate/domain/engines/portion_solver.dart';
import 'package:smart_plate/domain/models/models.dart';
import 'package:smart_plate/main.dart';
import 'package:smart_plate/presentation/state/app_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  final seedProductsJson =
      File('../shared/seed/products.json').readAsStringSync();
  final seedCategoriesJson =
      File('../shared/seed/categories.json').readAsStringSync();

  group('NutritionCalculator & Activity Quiz', () {
    test('calculates Mifflin-St Jeor BMR & TDEE accurately', () {
      final res = NutritionCalculator.calculate(
        sex: Sex.male,
        age: 30,
        heightCm: 178,
        weightKg: 78,
        activityLevel: 1.375,
        goalType: GoalType.maintain,
      );
      expect(res.bmr, 1748);
      expect(res.tdee, 2403);
      expect(res.targetKcal, 2403);
      expect(res.sugarLimitG, 25.0);
      expect(res.saltLimitG, 5.0);
    });

    test('evaluates "Not sure" activity quiz across levels', () {
      expect(
        NutritionCalculator.evaluateActivityQuiz(
          workStyle: 0,
          dailyWalk: 0,
          weeklyWorkouts: 0,
        ),
        1.2,
      );
      expect(
        NutritionCalculator.evaluateActivityQuiz(
          workStyle: 0,
          dailyWalk: 1,
          weeklyWorkouts: 1,
        ),
        1.375,
      );
      expect(
        NutritionCalculator.evaluateActivityQuiz(
          workStyle: 1,
          dailyWalk: 2,
          weeklyWorkouts: 2,
        ),
        1.55,
      );
      expect(
        NutritionCalculator.evaluateActivityQuiz(
          workStyle: 2,
          dailyWalk: 2,
          weeklyWorkouts: 3,
        ),
        1.725,
      );
    });
  });

  group('SQLite Offline-First DB, i18n, PortionSolver & Sync LWW', () {
    late AppDatabase db;

    setUp(() async {
      db = await AppDatabase.open(
        customPath: inMemoryDatabasePath,
        factoryOverride: databaseFactoryFfi,
        seedProductsJsonOverride: seedProductsJson,
        seedCategoriesJsonOverride: seedCategoriesJson,
      );
    });

    tearDown(() async {
      await db.db.close();
    });

    test('loads multilingual seed data and resolves RU/EN names', () async {
      final foodsMap = await db.getAllFoodsMap();
      expect(foodsMap.length, greaterThanOrEqualTo(20));

      final borscht = foodsMap['seed_soup_borscht']!;
      expect(borscht.localizedName('ru'), 'Борщ');
      expect(borscht.localizedName('en'), 'Borscht');
      expect(borscht.localizedName('de'), 'Borscht'); // Fallback to EN
    });

    test(
        'solves full-day portions with anchors and dynamically shrinks dinner when lunch is manually increased',
        () async {
      final foodsMap = await db.getAllFoodsMap();
      final dayPlan = DayPlan(
        id: 'day_1',
        date: '2026-12-30',
        targetKcal: 2400,
        targetProtein: 125,
        targetFat: 75,
        targetCarbs: 306,
        targetSugarG: 25,
        targetSaltG: 5.0,
        saltingLevel: SaltingLevel.light,
        updatedAt: 1000,
        deviceId: 'test',
      );

      MealEntry entry(
        String id,
        MealSlot slot,
        String foodId, {
        PortionMode mode = PortionMode.auto,
        double grams = 200,
        double sugarTsp = 0,
      }) {
        return MealEntry(
          id: id,
          dayPlanId: dayPlan.id,
          mealSlot: slot,
          foodItemId: foodId,
          mode: mode,
          calculatedGrams: grams,
          manualGrams: grams,
          addedSugarTsp: sugarTsp,
          updatedAt: 1000,
          deviceId: 'test',
        );
      }

      final initial = [
        entry('e1', MealSlot.snacks, 'seed_drink_tea',
            mode: PortionMode.anchor, grams: 400, sugarTsp: 3),
        entry('e2', MealSlot.snacks, 'seed_drink_coffee_milk_50_50',
            mode: PortionMode.anchor, grams: 250),
        entry('e3', MealSlot.dinner, 'seed_addon_salami',
            mode: PortionMode.anchor, grams: 30),
        entry('e4', MealSlot.breakfast, 'seed_egg_fried'),
        entry('e5', MealSlot.breakfast, 'seed_garnish_potato_fried'),
        entry('e6', MealSlot.lunch, 'seed_soup_borscht'),
        entry('e7', MealSlot.lunch, 'seed_meat_chicken_oven'),
        entry('e8', MealSlot.lunch, 'seed_garnish_rice'),
        entry('e9', MealSlot.dinner, 'seed_garnish_pasta'),
        entry('e10', MealSlot.dinner, 'seed_meat_chicken_airfryer'),
      ];

      final solved = PortionSolver.solveDayPortions(
        dayPlan: dayPlan,
        entries: initial,
        foodsById: foodsMap,
      );
      final summary = PortionSolver.summarizeDay(
        dayPlan: dayPlan,
        entries: solved,
        foodsById: foodsMap,
      );

      // Total planned calories should closely match 2400 kcal (+/- 25 kcal due to 5g rounding)
      expect(summary.planned.kcal, closeTo(2400, 25));

      final borschtEntry = solved.firstWhere((e) => e.id == 'e6');
      expect(borschtEntry.effectiveGrams, inInclusiveRange(250, 360));

      final dinnerPastaBefore =
          solved.firstWhere((e) => e.id == 'e9').effectiveGrams;

      // User manually scoops 320g of rice at lunch instead of auto portion, and marks breakfast + lunch eaten
      final modified = solved.map((e) {
        if (e.mealSlot == MealSlot.breakfast) {
          return e.copyWith(isEaten: true);
        }
        if (e.id == 'e8') {
          return e.copyWith(
            mode: PortionMode.lockedManual,
            manualGrams: 320,
            isEaten: true,
          );
        }
        if (e.mealSlot == MealSlot.lunch) {
          return e.copyWith(isEaten: true);
        }
        return e;
      }).toList();

      final recalculated = PortionSolver.solveDayPortions(
        dayPlan: dayPlan,
        entries: modified,
        foodsById: foodsMap,
      );
      final dinnerPastaAfter =
          recalculated.firstWhere((e) => e.id == 'e9').effectiveGrams;

      expect(dinnerPastaAfter, lessThan(dinnerPastaBefore));
    });

    test('applies remote AI-created food via LWW sync into local SQLite',
        () async {
      await db.applyRemoteChanges({
        'food_items': [
          {
            'id': 'ai_shawarma_1',
            'name': 'Домашняя шаурма с курицей',
            'names_i18n_json':
                '{"ru":"Домашняя шаурма с курицей","en":"Homemade chicken wrap"}',
            'category_code': 'mixed_main',
            'role': 'mixed',
            'kcal_100g': 185.0,
            'protein_100g': 12.5,
            'fat_100g': 7.0,
            'carbs_100g': 18.0,
            'sugar_100g': 1.5,
            'salt_100g': 0.75,
            'unit_label': 'порция',
            'unit_labels_i18n_json': '{"ru":"порция","en":"serving"}',
            'unit_grams': 280.0,
            'min_portion_g': 150.0,
            'max_portion_g': 450.0,
            'is_composite': 0,
            'is_anchor_default': 0,
            'supports_sugar_tsp': 0,
            'source': 'ai',
            'ai_description': 'домашняя шаурма с курицей без майонеза',
            'usage_count': 1,
            'updated_at': 1800000000000,
            'is_deleted': 0,
            'device_id': 'mcp-ai',
          }
        ],
      });

      final foods = await db.getAllFoodsMap();
      final aiDish = foods['ai_shawarma_1'];
      expect(aiDish, isNotNull);
      expect(aiDish!.source, 'ai');
      expect(aiDish.localizedName('en'), 'Homemade chicken wrap');
      expect(aiDish.syncStatus, SyncStatus.synced);
    });
  });

  testWidgets('SmartPlateApp renders onboarding in RU and switches to EN',
      (WidgetTester tester) async {
    final db = await AppDatabase.open(
      customPath: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
      seedProductsJsonOverride: seedProductsJson,
      seedCategoriesJsonOverride: seedCategoriesJson,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const SmartPlateApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ваши ориентиры питания'), findsOneWidget);

    // Switch language to EN
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('Your Nutrition Targets'), findsOneWidget);
    await db.db.close();
  });
}
