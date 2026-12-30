import 'dart:math' as math;
import '../models/models.dart';

class NutritionTotals {
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final double sugarG;
  final double saltG;

  const NutritionTotals({
    this.kcal = 0,
    this.proteinG = 0,
    this.fatG = 0,
    this.carbsG = 0,
    this.sugarG = 0,
    this.saltG = 0,
  });

  NutritionTotals operator +(NutritionTotals other) => NutritionTotals(
        kcal: kcal + other.kcal,
        proteinG: proteinG + other.proteinG,
        fatG: fatG + other.fatG,
        carbsG: carbsG + other.carbsG,
        sugarG: sugarG + other.sugarG,
        saltG: saltG + other.saltG,
      );
}

class DayNutritionSummary {
  final NutritionTotals planned;
  final NutritionTotals eaten;
  final double cookingSaltG;
  final double pinchesSaltG;

  const DayNutritionSummary({
    required this.planned,
    required this.eaten,
    required this.cookingSaltG,
    required this.pinchesSaltG,
  });
}

class PortionSolver {
  static double roundTo5(double grams) {
    return (grams / 5.0).round() * 5.0;
  }

  /// Calculates nutrition of a single meal entry including added sugar & salt pinches.
  static NutritionTotals entryNutrition(MealEntry entry, FoodItem? food) {
    if (food == null) return const NutritionTotals();
    final factor = entry.effectiveGrams / 100.0;
    final sugarAddedG = entry.addedSugarGrams;
    final sugarAddedKcal = sugarAddedG * 4.0;
    final saltAddedG = entry.addedSaltGrams;

    return NutritionTotals(
      kcal: food.kcal100g * factor + sugarAddedKcal,
      proteinG: food.protein100g * factor,
      fatG: food.fat100g * factor,
      carbsG: food.carbs100g * factor + sugarAddedG,
      sugarG: food.sugar100g * factor + sugarAddedG,
      saltG: food.salt100g * factor + saltAddedG,
    );
  }

  /// Extra cooking salt heuristic per main meal slot (breakfast/lunch/dinner) that has cooked dishes.
  static double saltingGramsPerMainMeal(SaltingLevel level) {
    switch (level) {
      case SaltingLevel.none:
        return 0.0;
      case SaltingLevel.light:
        return 0.4;
      case SaltingLevel.medium:
        return 0.8;
      case SaltingLevel.heavy:
        return 1.3;
    }
  }

  /// Recomputes `calculatedGrams` for all un-eaten `PortionMode.auto` entries in a day
  /// so total daily intake matches `dayPlan.targetKcal` and balances protein/carb roles.
  static List<MealEntry> solveDayPortions({
    required DayPlan dayPlan,
    required List<MealEntry> entries,
    required Map<String, FoodItem> foodsById,
    Map<MealSlot, double> mealRatios = UserProfile.defaultMealRatios,
  }) {
    if (entries.isEmpty) return entries;

    bool isFixed(MealEntry e) {
      if (e.mode != PortionMode.auto || e.isEaten) return true;
      final food = foodsById[e.foodItemId];
      if (food == null || food.kcal100g <= 1.0) return true;
      return false;
    }

    // 1. Subtract anchors, manual locks, eaten items, and added sugar kcal across ALL entries
    double fixedKcal = 0;
    double fixedProteinG = 0;

    for (final e in entries) {
      final food = foodsById[e.foodItemId];
      if (isFixed(e)) {
        final totals = entryNutrition(e, food);
        fixedKcal += totals.kcal;
        fixedProteinG += totals.proteinG;
      } else {
        // Even on an auto entry, added sugar teaspoons are fixed calories
        fixedKcal += e.addedSugarGrams * 4.0;
      }
    }

    final remainingKcal = math.max(0.0, dayPlan.targetKcal - fixedKcal);
    final remainingProteinNeed =
        math.max(0.0, dayPlan.targetProtein - fixedProteinG);

    // Group tunable auto entries by slot
    final autoBySlot = <MealSlot, List<MealEntry>>{};
    for (final e in entries) {
      if (!isFixed(e)) {
        autoBySlot.putIfAbsent(e.mealSlot, () => []).add(e);
      }
    }

    if (autoBySlot.isEmpty) {
      // Ensure 0-kcal auto items (like unsweetened tea) keep their default unitGrams
      return entries.map((e) {
        if (e.mode == PortionMode.auto && !e.isEaten) {
          final food = foodsById[e.foodItemId];
          if (food != null && food.kcal100g <= 1.0) {
            return e.copyWith(calculatedGrams: food.unitGrams);
          }
        }
        return e;
      }).toList();
    }

    // 2. Normalize meal ratios for slots that actually contain auto items.
    // Also account for fixed items ALREADY inside an auto slot so a slot with a large
    // manual lock doesn't double-dip!
    final rawSlotTargets = <MealSlot, double>{};
    double totalAutoSlotWeight = 0;
    for (final slot in autoBySlot.keys) {
      totalAutoSlotWeight += (mealRatios[slot] ?? 0.25);
    }
    if (totalAutoSlotWeight <= 0) totalAutoSlotWeight = 1.0;

    // Total budget across slots that contain auto items = remainingKcal + fixedInsideAutoSlots
    double fixedInsideAutoSlots = 0;
    final fixedPerSlot = <MealSlot, double>{};
    for (final e in entries) {
      if (autoBySlot.containsKey(e.mealSlot) && isFixed(e)) {
        final k = entryNutrition(e, foodsById[e.foodItemId]).kcal;
        fixedInsideAutoSlots += k;
        fixedPerSlot[e.mealSlot] = (fixedPerSlot[e.mealSlot] ?? 0) + k;
      }
    }

    final distributableAcrossActiveSlots = remainingKcal + fixedInsideAutoSlots;
    double positiveNetSum = 0;
    for (final slot in autoBySlot.keys) {
      final share = (mealRatios[slot] ?? 0.25) / totalAutoSlotWeight;
      final grossSlotTarget = distributableAcrossActiveSlots * share;
      final netForAuto =
          math.max(40.0, grossSlotTarget - (fixedPerSlot[slot] ?? 0));
      rawSlotTargets[slot] = netForAuto;
      positiveNetSum += netForAuto;
    }

    // Re-scale net slot budgets so their exact sum equals `remainingKcal`
    final slotBudgets = <MealSlot, double>{};
    for (final slot in autoBySlot.keys) {
      slotBudgets[slot] = positiveNetSum > 0
          ? remainingKcal * (rawSlotTargets[slot]! / positiveNetSum)
          : 0.0;
    }

    // Slight protein preference factor if day needs strong protein density
    final bool boostProtein =
        remainingKcal > 0 && (remainingProteinNeed * 4.0 / remainingKcal) > 0.22;

    // 3. Solve portions inside each slot
    final solvedGramsById = <String, double>{};

    for (final slotEntry in autoBySlot.entries) {
      final slot = slotEntry.key;
      final slotItems = slotEntry.value;
      double budget = slotBudgets[slot] ?? 0.0;

      // Step 3a: Handle soups first with comfortable bowl size (e.g. 350g, capped to <= 40% of slot budget if other items exist)
      final soups = <MealEntry>[];
      final others = <MealEntry>[];
      for (final item in slotItems) {
        final food = foodsById[item.foodItemId]!;
        if (food.role == 'soup') {
          soups.add(item);
        } else {
          others.add(item);
        }
      }

      if (soups.isNotEmpty && others.isNotEmpty) {
        for (final soupEntry in soups) {
          final food = foodsById[soupEntry.foodItemId]!;
          final defaultSoupKcal = (food.unitGrams / 100.0) * food.kcal100g;
          final maxSoupKcal = (budget * 0.38) / soups.length;
          final targetSoupKcal = math.min(defaultSoupKcal, maxSoupKcal);
          final rawG = (targetSoupKcal / food.kcal100g) * 100.0;
          final clampedG = roundTo5(rawG).clamp(
            food.minPortionG,
            food.maxPortionG,
          );
          solvedGramsById[soupEntry.id] = clampedG;
          budget = math.max(0.0, budget - (clampedG / 100.0) * food.kcal100g);
        }
      } else {
        // Only soup(s) in this slot, treat them as normal tunable items within bounds
        others.addAll(soups);
      }

      if (others.isEmpty) continue;

      // Step 3b: Role-based calorie weighting with 2-pass clamp redistribution
      double roleWeight(FoodItem f) {
        switch (f.role) {
          case 'protein':
            return boostProtein ? 0.56 : 0.50;
          case 'carb':
            return boostProtein ? 0.44 : 0.50;
          case 'mixed':
            return 0.75;
          case 'soup':
            return 0.45;
          case 'salad':
            return 0.22;
          case 'addon':
            return 0.20;
          case 'drink':
            return 0.15;
          default:
            return 0.50;
        }
      }

      var unlocked = List<MealEntry>.from(others);
      var remainingSlotBudget = budget;

      for (int pass = 0; pass < 3 && unlocked.isNotEmpty; pass++) {
        double weightSum = 0;
        for (final e in unlocked) {
          weightSum += roleWeight(foodsById[e.foodItemId]!);
        }
        if (weightSum <= 0) weightSum = unlocked.length.toDouble();

        bool anyClampedThisPass = false;
        final nextUnlocked = <MealEntry>[];

        for (final e in unlocked) {
          final food = foodsById[e.foodItemId]!;
          final share = roleWeight(food) / weightSum;
          final itemKcal = remainingSlotBudget * share;
          final rawGrams = (itemKcal / food.kcal100g) * 100.0;

          if (rawGrams < food.minPortionG) {
            solvedGramsById[e.id] = food.minPortionG;
            remainingSlotBudget = math.max(
              0.0,
              remainingSlotBudget - (food.minPortionG / 100.0) * food.kcal100g,
            );
            anyClampedThisPass = true;
          } else if (rawGrams > food.maxPortionG) {
            solvedGramsById[e.id] = food.maxPortionG;
            remainingSlotBudget = math.max(
              0.0,
              remainingSlotBudget - (food.maxPortionG / 100.0) * food.kcal100g,
            );
            anyClampedThisPass = true;
          } else {
            nextUnlocked.add(e);
            solvedGramsById[e.id] =
                roundTo5(rawGrams).clamp(food.minPortionG, food.maxPortionG);
          }
        }

        if (!anyClampedThisPass) break;
        unlocked = nextUnlocked;
      }
    }

    // 4. Produce updated entries list
    final now = DateTime.now().millisecondsSinceEpoch;
    return entries.map((e) {
      if (solvedGramsById.containsKey(e.id)) {
        final newG = solvedGramsById[e.id]!;
        if ((newG - e.calculatedGrams).abs() >= 0.5) {
          return e.copyWith(
            calculatedGrams: newG,
            updatedAt: now,
            syncStatus: SyncStatus.pending,
          );
        }
      } else if (e.mode == PortionMode.auto && !e.isEaten) {
        final food = foodsById[e.foodItemId];
        if (food != null && food.kcal100g <= 1.0) {
          return e.copyWith(calculatedGrams: food.unitGrams);
        }
      }
      return e;
    }).toList();
  }

  /// Computes full day summary (eaten vs planned, including cooking salt & extra pinches).
  static DayNutritionSummary summarizeDay({
    required DayPlan dayPlan,
    required List<MealEntry> entries,
    required Map<String, FoodItem> foodsById,
  }) {
    var planned = const NutritionTotals();
    var eaten = const NutritionTotals();

    final cookedMainSlotsWithFood = <MealSlot>{};
    final eatenMainSlotsWithFood = <MealSlot>{};

    for (final e in entries) {
      final food = foodsById[e.foodItemId];
      final t = entryNutrition(e, food);
      planned = planned + t;
      if (e.isEaten) {
        eaten = eaten + t;
      }

      if (e.mealSlot != MealSlot.snacks &&
          food != null &&
          food.role != 'drink') {
        cookedMainSlotsWithFood.add(e.mealSlot);
        if (e.isEaten) {
          eatenMainSlotsWithFood.add(e.mealSlot);
        }
      }
    }

    final saltPerMain = saltingGramsPerMainMeal(dayPlan.saltingLevel);
    final plannedCookingSalt = cookedMainSlotsWithFood.length * saltPerMain;
    final eatenCookingSalt = eatenMainSlotsWithFood.length * saltPerMain;
    final pinchesSalt = dayPlan.extraSaltPinches * 0.35;

    planned = NutritionTotals(
      kcal: planned.kcal,
      proteinG: planned.proteinG,
      fatG: planned.fatG,
      carbsG: planned.carbsG,
      sugarG: planned.sugarG,
      saltG: planned.saltG + plannedCookingSalt + pinchesSalt,
    );

    eaten = NutritionTotals(
      kcal: eaten.kcal,
      proteinG: eaten.proteinG,
      fatG: eaten.fatG,
      carbsG: eaten.carbsG,
      sugarG: eaten.sugarG,
      saltG: eaten.saltG + eatenCookingSalt + pinchesSalt,
    );

    return DayNutritionSummary(
      planned: planned,
      eaten: eaten,
      cookingSaltG: plannedCookingSalt,
      pinchesSaltG: pinchesSalt,
    );
  }
}
