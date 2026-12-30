import 'dart:math' as math;
import '../models/models.dart';

class CalculatedTargets {
  final int bmr;
  final int tdee;
  final int targetKcal;
  final int proteinG;
  final int fatG;
  final int carbsG;
  final double sugarLimitG;
  final double sugarSoftMaxG;
  final double saltLimitG;

  const CalculatedTargets({
    required this.bmr,
    required this.tdee,
    required this.targetKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    this.sugarLimitG = 25.0,
    this.sugarSoftMaxG = 50.0,
    this.saltLimitG = 5.0,
  });
}

class CompositeMacrosResult {
  final double kcal100g;
  final double protein100g;
  final double fat100g;
  final double carbs100g;
  final double sugar100g;
  final double salt100g;
  final double totalCookedGrams;

  const CompositeMacrosResult({
    required this.kcal100g,
    required this.protein100g,
    required this.fat100g,
    required this.carbs100g,
    required this.sugar100g,
    required this.salt100g,
    required this.totalCookedGrams,
  });
}

class NutritionCalculator {
  /// Mifflin-St Jeor formula + gentle goal adjustment + WHO salt/sugar limits.
  static CalculatedTargets calculate({
    required Sex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required double activityLevel,
    required GoalType goalType,
  }) {
    final base = 10.0 * weightKg + 6.25 * heightCm - 5.0 * age;
    final bmrRaw = sex == Sex.male ? base + 5.0 : base - 161.0;
    final bmr = math.max(1000, bmrRaw.round());
    final tdee = (bmrRaw * activityLevel).round();

    double goalMultiplier = 1.0;
    switch (goalType) {
      case GoalType.maintain:
        goalMultiplier = 1.0;
        break;
      case GoalType.lose:
        goalMultiplier = 0.88; // Gentle -12% deficit without crash dieting
        break;
      case GoalType.gain:
        goalMultiplier = 1.10; // Gentle +10% surplus
        break;
    }

    final targetKcal = math.max(1200, (tdee * goalMultiplier).round());

    // Balanced everyday macros:
    // Protein ~1.6 g/kg (clamped to 18%..30% of kcal)
    // Fat ~0.95 g/kg (clamped to 25%..35% of kcal)
    // Carbs = remaining kcal
    int proteinG = (weightKg * 1.6).round();
    final minProtein = ((targetKcal * 0.18) / 4.0).round();
    final maxProtein = ((targetKcal * 0.30) / 4.0).round();
    proteinG = proteinG.clamp(minProtein, maxProtein);

    int fatG = (weightKg * 0.95).round();
    final minFat = ((targetKcal * 0.25) / 9.0).round();
    final maxFat = ((targetKcal * 0.35) / 9.0).round();
    fatG = fatG.clamp(minFat, maxFat);

    final remainingKcal = math.max(
      200,
      targetKcal - (proteinG * 4) - (fatG * 9),
    );
    final carbsG = (remainingKcal / 4.0).round();

    return CalculatedTargets(
      bmr: bmr,
      tdee: tdee,
      targetKcal: targetKcal,
      proteinG: proteinG,
      fatG: fatG,
      carbsG: carbsG,
      sugarLimitG: 25.0, // WHO ideal target (< 25g, soft upper limit < 50g)
      sugarSoftMaxG: 50.0,
      saltLimitG: 5.0, // WHO salt recommendation (< 5g/day)
    );
  }

  /// Evaluates the 3-question "Not sure" activity quiz and returns one of
  /// [1.2, 1.375, 1.55, 1.725].
  /// - [workStyle]: 0 (desk), 1 (mixed), 2 (active/physical)
  /// - [dailyWalk]: 0 (<4k steps), 1 (4k-8k), 2 (8k-12k+)
  /// - [weeklyWorkouts]: 0 (none), 1 (1-2x), 2 (3-4x), 3 (5+x)
  static double evaluateActivityQuiz({
    required int workStyle,
    required int dailyWalk,
    required int weeklyWorkouts,
  }) {
    final score = workStyle.clamp(0, 2) +
        dailyWalk.clamp(0, 2) +
        weeklyWorkouts.clamp(0, 3);
    if (score <= 1) return 1.2;
    if (score <= 3) return 1.375;
    if (score <= 5) return 1.55;
    return 1.725;
  }

  /// Calculates per-100g nutrition for a composite dish (e.g. a pot of borscht).
  static CompositeMacrosResult computeCompositePer100g({
    required List<({FoodItem food, double grams})> ingredients,
    double waterGrams = 0,
    double? finalCookedWeightGrams,
  }) {
    double totalKcal = 0;
    double totalProtein = 0;
    double totalFat = 0;
    double totalCarbs = 0;
    double totalSugar = 0;
    double totalSalt = 0;
    double rawWeight = waterGrams;

    for (final item in ingredients) {
      if (item.grams <= 0) continue;
      final factor = item.grams / 100.0;
      totalKcal += item.food.kcal100g * factor;
      totalProtein += item.food.protein100g * factor;
      totalFat += item.food.fat100g * factor;
      totalCarbs += item.food.carbs100g * factor;
      totalSugar += item.food.sugar100g * factor;
      totalSalt += item.food.salt100g * factor;
      rawWeight += item.grams;
    }

    final effectiveWeight = math.max(
      1.0,
      (finalCookedWeightGrams != null && finalCookedWeightGrams > 0)
          ? finalCookedWeightGrams
          : rawWeight,
    );

    final per100 = 100.0 / effectiveWeight;
    double round1(double v) => (v * 10).roundToDouble() / 10.0;
    double round2(double v) => (v * 100).roundToDouble() / 100.0;

    return CompositeMacrosResult(
      kcal100g: round1(totalKcal * per100),
      protein100g: round1(totalProtein * per100),
      fat100g: round1(totalFat * per100),
      carbs100g: round1(totalCarbs * per100),
      sugar100g: round1(totalSugar * per100),
      salt100g: round2(totalSalt * per100),
      totalCookedGrams: effectiveWeight,
    );
  }
}
