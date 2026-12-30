export interface FoodDoc {
  id: string;
  name: string;
  category_code: string;
  role: string;
  kcal_100g: number;
  protein_100g: number;
  fat_100g: number;
  carbs_100g: number;
  sugar_100g: number;
  salt_100g: number;
  unit_grams: number;
  min_portion_g: number;
  max_portion_g: number;
}

export interface DayPlanDoc {
  id: string;
  date: string;
  target_kcal: number;
  target_protein: number;
  target_fat: number;
  target_carbs: number;
  target_sugar_g: number;
  target_salt_g: number;
  salting_level: string;
  extra_salt_pinches: number;
}

export interface MealEntryDoc {
  id: string;
  day_plan_id: string;
  meal_slot: 'breakfast' | 'lunch' | 'dinner' | 'snacks';
  food_item_id: string;
  mode: 'auto' | 'anchor' | 'lockedManual';
  calculated_grams: number;
  manual_grams: number;
  added_sugar_tsp: number;
  sugar_tsp_heaped: number;
  added_salt_pinches: number;
  is_eaten: number;
  sort_order: number;
  updated_at: number;
  server_updated_at?: number;
  is_deleted?: number;
  device_id?: string;
}

export function calculateMifflinTargets(params: {
  sex: 'male' | 'female';
  age: number;
  height_cm: number;
  weight_kg: number;
  activity_level: number;
  goal_type: 'maintain' | 'lose' | 'gain';
}) {
  const base = 10 * params.weight_kg + 6.25 * params.height_cm - 5 * params.age;
  const bmrRaw = params.sex === 'male' ? base + 5 : base - 161;
  const bmr = Math.max(1000, Math.round(bmrRaw));
  const tdee = Math.round(bmrRaw * params.activity_level);
  const mult =
    params.goal_type === 'lose' ? 0.88 : params.goal_type === 'gain' ? 1.1 : 1.0;
  const target_kcal = Math.max(1200, Math.round(tdee * mult));

  const clamp = (v: number, min: number, max: number) =>
    Math.min(max, Math.max(min, v));

  const target_protein = clamp(
    Math.round(params.weight_kg * 1.6),
    Math.round((target_kcal * 0.18) / 4),
    Math.round((target_kcal * 0.3) / 4),
  );
  const target_fat = clamp(
    Math.round(params.weight_kg * 0.95),
    Math.round((target_kcal * 0.25) / 9),
    Math.round((target_kcal * 0.35) / 9),
  );
  const remKcal = Math.max(200, target_kcal - target_protein * 4 - target_fat * 9);
  const target_carbs = Math.round(remKcal / 4);

  return {
    bmr,
    tdee,
    target_kcal,
    target_protein,
    target_fat,
    target_carbs,
    sugar_limit_g: 25,
    salt_limit_g: 5.0,
  };
}

export function roundTo5(grams: number): number {
  return Math.round(grams / 5) * 5;
}

export function effectiveGrams(entry: MealEntryDoc): number {
  return entry.mode === 'auto' ? entry.calculated_grams : entry.manual_grams;
}

export function entryNutrition(entry: MealEntryDoc, food?: FoodDoc) {
  if (!food) {
    return { kcal: 0, proteinG: 0, fatG: 0, carbsG: 0, sugarG: 0, saltG: 0 };
  }
  const factor = effectiveGrams(entry) / 100;
  const sugarAddedG = entry.added_sugar_tsp * (entry.sugar_tsp_heaped ? 7 : 5);
  const sugarAddedKcal = sugarAddedG * 4;
  const saltAddedG = (entry.added_salt_pinches || 0) * 0.35;

  return {
    kcal: food.kcal_100g * factor + sugarAddedKcal,
    proteinG: food.protein_100g * factor,
    fatG: food.fat_100g * factor,
    carbsG: food.carbs_100g * factor + sugarAddedG,
    sugarG: food.sugar_100g * factor + sugarAddedG,
    saltG: food.salt_100g * factor + saltAddedG,
  };
}

export function solveDayPortions(
  dayPlan: DayPlanDoc,
  entries: MealEntryDoc[],
  foodsById: Map<string, FoodDoc>,
  mealRatios: Record<string, number> = {
    breakfast: 0.25,
    lunch: 0.4,
    dinner: 0.3,
    snacks: 0.05,
  },
): MealEntryDoc[] {
  if (entries.length === 0) return entries;

  const isFixed = (e: MealEntryDoc): boolean => {
    if (e.mode !== 'auto' || e.is_eaten === 1) return true;
    const f = foodsById.get(e.food_item_id);
    return !f || f.kcal_100g <= 1;
  };

  let fixedKcal = 0;
  let fixedProtein = 0;
  for (const e of entries) {
    const f = foodsById.get(e.food_item_id);
    if (isFixed(e)) {
      const n = entryNutrition(e, f);
      fixedKcal += n.kcal;
      fixedProtein += n.proteinG;
    } else {
      const sugarG = e.added_sugar_tsp * (e.sugar_tsp_heaped ? 7 : 5);
      fixedKcal += sugarG * 4;
    }
  }

  const remainingKcal = Math.max(0, dayPlan.target_kcal - fixedKcal);
  const remainingProtein = Math.max(0, dayPlan.target_protein - fixedProtein);

  const autoBySlot = new Map<string, MealEntryDoc[]>();
  for (const e of entries) {
    if (!isFixed(e)) {
      const arr = autoBySlot.get(e.meal_slot) ?? [];
      arr.push(e);
      autoBySlot.set(e.meal_slot, arr);
    }
  }

  if (autoBySlot.size === 0) return entries;

  let totalSlotWeight = 0;
  for (const slot of autoBySlot.keys()) {
    totalSlotWeight += mealRatios[slot] ?? 0.25;
  }
  if (totalSlotWeight <= 0) totalSlotWeight = 1;

  let fixedInsideAutoSlots = 0;
  const fixedPerSlot = new Map<string, number>();
  for (const e of entries) {
    if (autoBySlot.has(e.meal_slot) && isFixed(e)) {
      const k = entryNutrition(e, foodsById.get(e.food_item_id)).kcal;
      fixedInsideAutoSlots += k;
      fixedPerSlot.set(e.meal_slot, (fixedPerSlot.get(e.meal_slot) ?? 0) + k);
    }
  }

  const distributable = remainingKcal + fixedInsideAutoSlots;
  const rawTargets = new Map<string, number>();
  let positiveSum = 0;
  for (const slot of autoBySlot.keys()) {
    const share = (mealRatios[slot] ?? 0.25) / totalSlotWeight;
    const gross = distributable * share;
    const net = Math.max(40, gross - (fixedPerSlot.get(slot) ?? 0));
    rawTargets.set(slot, net);
    positiveSum += net;
  }

  const boostProtein =
    remainingKcal > 0 && (remainingProtein * 4) / remainingKcal > 0.22;

  const roleWeight = (role: string): number => {
    switch (role) {
      case 'protein':
        return boostProtein ? 0.56 : 0.5;
      case 'carb':
        return boostProtein ? 0.44 : 0.5;
      case 'mixed':
        return 0.75;
      case 'soup':
        return 0.45;
      case 'salad':
        return 0.22;
      case 'addon':
        return 0.2;
      case 'drink':
        return 0.15;
      default:
        return 0.5;
    }
  };

  const solved = new Map<string, number>();
  for (const [slot, items] of autoBySlot.entries()) {
    let budget =
      positiveSum > 0
        ? remainingKcal * ((rawTargets.get(slot) ?? 0) / positiveSum)
        : 0;

    const soups = items.filter(
      (i) => foodsById.get(i.food_item_id)?.role === 'soup',
    );
    const others = items.filter(
      (i) => foodsById.get(i.food_item_id)?.role !== 'soup',
    );

    if (soups.length > 0 && others.length > 0) {
      for (const s of soups) {
        const f = foodsById.get(s.food_item_id)!;
        const defKcal = (f.unit_grams / 100) * f.kcal_100g;
        const maxKcal = (budget * 0.38) / soups.length;
        const targetKcal = Math.min(defKcal, maxKcal);
        const rawG = (targetKcal / f.kcal_100g) * 100;
        const g = Math.min(
          f.max_portion_g,
          Math.max(f.min_portion_g, roundTo5(rawG)),
        );
        solved.set(s.id, g);
        budget = Math.max(0, budget - (g / 100) * f.kcal_100g);
      }
    } else {
      others.push(...soups);
    }

    let unlocked = [...others];
    let remBudget = budget;

    for (let pass = 0; pass < 3 && unlocked.length > 0; pass++) {
      let wSum = 0;
      for (const u of unlocked) {
        wSum += roleWeight(foodsById.get(u.food_item_id)!.role);
      }
      if (wSum <= 0) wSum = unlocked.length;

      let clamped = false;
      const nextUnlocked: MealEntryDoc[] = [];

      for (const u of unlocked) {
        const f = foodsById.get(u.food_item_id)!;
        const itemKcal = remBudget * (roleWeight(f.role) / wSum);
        const rawG = (itemKcal / f.kcal_100g) * 100;

        if (rawG < f.min_portion_g) {
          solved.set(u.id, f.min_portion_g);
          remBudget = Math.max(0, remBudget - (f.min_portion_g / 100) * f.kcal_100g);
          clamped = true;
        } else if (rawG > f.max_portion_g) {
          solved.set(u.id, f.max_portion_g);
          remBudget = Math.max(0, remBudget - (f.max_portion_g / 100) * f.kcal_100g);
          clamped = true;
        } else {
          nextUnlocked.push(u);
          solved.set(
            u.id,
            Math.min(f.max_portion_g, Math.max(f.min_portion_g, roundTo5(rawG))),
          );
        }
      }
      if (!clamped) break;
      unlocked = nextUnlocked;
    }
  }

  const now = Date.now();
  return entries.map((e) => {
    if (solved.has(e.id)) {
      return {
        ...e,
        calculated_grams: solved.get(e.id)!,
        updated_at: now,
        server_updated_at: now,
      };
    }
    return e;
  });
}

export function summarizeDay(
  dayPlan: DayPlanDoc,
  entries: MealEntryDoc[],
  foodsById: Map<string, FoodDoc>,
) {
  const planned = { kcal: 0, proteinG: 0, fatG: 0, carbsG: 0, sugarG: 0, saltG: 0 };
  const eaten = { kcal: 0, proteinG: 0, fatG: 0, carbsG: 0, sugarG: 0, saltG: 0 };

  const cookedSlots = new Set<string>();
  const eatenCookedSlots = new Set<string>();

  for (const e of entries) {
    const f = foodsById.get(e.food_item_id);
    const t = entryNutrition(e, f);
    planned.kcal += t.kcal;
    planned.proteinG += t.proteinG;
    planned.fatG += t.fatG;
    planned.carbsG += t.carbsG;
    planned.sugarG += t.sugarG;
    planned.saltG += t.saltG;

    if (e.is_eaten === 1) {
      eaten.kcal += t.kcal;
      eaten.proteinG += t.proteinG;
      eaten.fatG += t.fatG;
      eaten.carbsG += t.carbsG;
      eaten.sugarG += t.sugarG;
      eaten.saltG += t.saltG;
    }

    if (e.meal_slot !== 'snacks' && f && f.role !== 'drink') {
      cookedSlots.add(e.meal_slot);
      if (e.is_eaten === 1) eatenCookedSlots.add(e.meal_slot);
    }
  }

  const saltMap: Record<string, number> = {
    none: 0,
    light: 0.4,
    medium: 0.8,
    heavy: 1.3,
  };
  const perMealSalt = saltMap[dayPlan.salting_level] ?? 0.4;
  const pinchesSalt = (dayPlan.extra_salt_pinches || 0) * 0.35;

  planned.saltG += cookedSlots.size * perMealSalt + pinchesSalt;
  eaten.saltG += eatenCookedSlots.size * perMealSalt + pinchesSalt;

  return { planned, eaten };
}
