import 'dart:convert';
import 'dart:io';

import 'package:smart_plate/domain/engines/nutrition_calculator.dart';
import 'package:smart_plate/domain/engines/portion_solver.dart';
import 'package:smart_plate/domain/models/models.dart';

void _assert(bool condition, String message) {
  if (!condition) {
    throw StateError('Assertion failed: $message');
  }
}

void main() {
  // 1. Verify Mifflin-St Jeor & Activity Quiz
  final targets = NutritionCalculator.calculate(
    sex: Sex.male,
    age: 30,
    heightCm: 178,
    weightKg: 78,
    activityLevel: 1.375,
    goalType: GoalType.maintain,
  );
  _assert(targets.bmr == 1748, 'Expected BMR 1748, got ${targets.bmr}');
  _assert(targets.targetKcal == 2403, 'Expected TDEE 2403, got ${targets.targetKcal}');

  final quizFactor = NutritionCalculator.evaluateActivityQuiz(
    workStyle: 0,
    dailyWalk: 1,
    weeklyWorkouts: 1,
  );
  _assert(quizFactor == 1.375, 'Expected quiz factor 1.375, got $quizFactor');

  // 2. Load multilingual seed data & verify i18n fallback
  final rawProducts = jsonDecode(
    File('../shared/seed/products.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final foodsById = <String, FoodItem>{};
  for (final item in (rawProducts['products'] as List<dynamic>)) {
    final m = item as Map<String, dynamic>;
    final per = m['per100g'] as Map<String, dynamic>;
    final unit = m['unit'] as Map<String, dynamic>;
    final bounds = (m['boundsGrams'] as List<dynamic>?) ?? [50, 400];
    final names = (m['names'] as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v.toString()));
    final unitLabels = (unit['labels'] as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v.toString()));
    final food = FoodItem(
      id: m['id'] as String,
      name: names['ru']!,
      namesI18n: names,
      categoryCode: m['category'] as String,
      role: m['role'] as String,
      kcal100g: (per['kcal'] as num).toDouble(),
      protein100g: (per['protein'] as num).toDouble(),
      fat100g: (per['fat'] as num).toDouble(),
      carbs100g: (per['carbs'] as num).toDouble(),
      sugar100g: (per['sugar'] as num).toDouble(),
      salt100g: (per['salt'] as num).toDouble(),
      unitLabel: unitLabels['ru']!,
      unitLabelsI18n: unitLabels,
      unitGrams: (unit['grams'] as num).toDouble(),
      minPortionG: (bounds[0] as num).toDouble(),
      maxPortionG: (bounds[1] as num).toDouble(),
      isAnchorDefault: (m['isAnchorDefault'] as bool?) ?? false,
      supportsSugarTsp: (m['supportsSugarTsp'] as bool?) ?? false,
      updatedAt: 1,
      deviceId: 'verify',
    );
    foodsById[food.id] = food;
  }

  _assert(foodsById['seed_soup_borscht']!.localizedName('ru') == 'Борщ', 'RU localization failed');
  _assert(foodsById['seed_soup_borscht']!.localizedName('en') == 'Borscht', 'EN localization failed');
  _assert(foodsById['seed_soup_borscht']!.localizedName('fr') == 'Borscht', 'Fallback localization failed');

  // 3. Verify PortionSolver on full day with anchors + live recalculation
  const dayPlan = DayPlan(
    id: 'day_verify',
    date: '2026-12-30',
    targetKcal: 2400,
    targetProtein: 125,
    targetFat: 75,
    targetCarbs: 306,
    targetSugarG: 25,
    targetSaltG: 5.0,
    saltingLevel: SaltingLevel.light,
    updatedAt: 1,
    deviceId: 'verify',
  );

  MealEntry make(
    String id,
    MealSlot slot,
    String foodId, {
    PortionMode mode = PortionMode.auto,
    double grams = 200,
    double sugarTsp = 0,
  }) =>
      MealEntry(
        id: id,
        dayPlanId: dayPlan.id,
        mealSlot: slot,
        foodItemId: foodId,
        mode: mode,
        calculatedGrams: grams,
        manualGrams: grams,
        addedSugarTsp: sugarTsp,
        updatedAt: 1,
        deviceId: 'verify',
      );

  final entries = [
    make('1', MealSlot.snacks, 'seed_drink_tea',
        mode: PortionMode.anchor, grams: 400, sugarTsp: 3),
    make('2', MealSlot.snacks, 'seed_drink_coffee_milk_50_50',
        mode: PortionMode.anchor, grams: 250),
    make('3', MealSlot.dinner, 'seed_addon_salami',
        mode: PortionMode.anchor, grams: 30),
    make('4', MealSlot.breakfast, 'seed_egg_fried'),
    make('5', MealSlot.breakfast, 'seed_garnish_potato_fried'),
    make('6', MealSlot.lunch, 'seed_soup_borscht'),
    make('7', MealSlot.lunch, 'seed_meat_chicken_oven'),
    make('8', MealSlot.lunch, 'seed_garnish_rice'),
    make('9', MealSlot.dinner, 'seed_garnish_pasta'),
    make('10', MealSlot.dinner, 'seed_meat_chicken_airfryer'),
  ];

  final solved = PortionSolver.solveDayPortions(
    dayPlan: dayPlan,
    entries: entries,
    foodsById: foodsById,
  );
  final summary = PortionSolver.summarizeDay(
    dayPlan: dayPlan,
    entries: solved,
    foodsById: foodsById,
  );

  _assert(
    (summary.planned.kcal - 2400).abs() <= 25,
    'Day kcal ${summary.planned.kcal} is not within 25 kcal of 2400 target',
  );

  final pastaBefore = solved.firstWhere((e) => e.id == '9').effectiveGrams;
  final afterManualLunch = PortionSolver.solveDayPortions(
    dayPlan: dayPlan,
    entries: solved.map((e) {
      if (e.id == '8') {
        return e.copyWith(
          mode: PortionMode.lockedManual,
          manualGrams: 330,
          isEaten: true,
        );
      }
      if (e.mealSlot == MealSlot.breakfast || e.mealSlot == MealSlot.lunch) {
        return e.copyWith(isEaten: true);
      }
      return e;
    }).toList(),
    foodsById: foodsById,
  );
  final pastaAfter =
      afterManualLunch.firstWhere((e) => e.id == '9').effectiveGrams;
  _assert(
    pastaAfter < pastaBefore,
    'Expected dinner pasta to shrink after manual extra rice ($pastaBefore -> $pastaAfter)',
  );

  stdout.writeln(
    'DOMAIN VERIFICATION PASSED: '
    'Planned=${summary.planned.kcal.round()} kcal, '
    'Protein=${summary.planned.proteinG.round()}g, '
    'Fat=${summary.planned.fatG.round()}g, '
    'Carbs=${summary.planned.carbsG.round()}g, '
    'Sugar=${summary.planned.sugarG.toStringAsFixed(1)}g, '
    'Salt=${summary.planned.saltG.toStringAsFixed(2)}g | '
    'Dinner pasta rebalance: ${pastaBefore.round()}g -> ${pastaAfter.round()}g',
  );
}
